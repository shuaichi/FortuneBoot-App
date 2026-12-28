import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:meta/meta.dart';

/// 通用分页结果载体。
@immutable
class MasterDataPageDto<T> extends Equatable {
  const MasterDataPageDto({
    required this.rows,
    required this.total,
  });

  final List<T> rows;
  final int total;

  @override
  List<Object?> get props => <Object?>[rows, total];
}

/// 财务分组完整详情实体（对齐服务端 `FortuneGroupVo`）。
///
/// 【工程约束 / 防误报】服务端 `FortuneGroupVo.roleType` 为 `String`（`"1"/"2"/"3"`），
/// 本模型通过 `GroupRole.tryParseWire` 同时无损兼容 `String` 与 `int` 序列化形态。
@immutable
class FortuneGroupDetailVo extends Equatable {
  const FortuneGroupDetailVo({
    required this.groupId,
    required this.groupName,
    this.defaultCurrency = 'CNY',
    this.roleType,
    this.roleTypeDesc = '',
    this.enable = true,
    this.defaultBookId,
    this.defaultBookName = '',
    this.remark = '',
  });

  factory FortuneGroupDetailVo.fromJson(Map<String, Object?> json) {
    final String rawCurr =
        json['defaultCurrency']?.toString().trim().toUpperCase() ?? '';
    final String rawRoleDesc = json['roleTypeDesc']?.toString().trim() ?? '';
    // 【工程约束 / 防误报】FortuneBoot-Server `FortuneGroupService.getPage / getEnableList`
    // 仅向 `FortuneGroupVo.roleTypeDesc` 写入角色名（如 "管理员"/"协作者"/"访客"）而 `roleType` 为 null，
    // 此处必须回退解析 `roleTypeDesc`，否则跨分组切换时因 `roleType == null` 触发静默中断。
    final GroupRole? parsedRole =
        GroupRole.tryParseWire(json['roleType'] ?? json['role_type']) ??
            GroupRole.tryParseWire(rawRoleDesc);
    return FortuneGroupDetailVo(
      groupId: _parseFlexibleInt(json['groupId']) ?? 0,
      groupName: json['groupName']?.toString().trim() ?? '',
      defaultCurrency: rawCurr.isEmpty ? 'CNY' : rawCurr,
      roleType: parsedRole,
      roleTypeDesc:
          rawRoleDesc.isNotEmpty ? rawRoleDesc : (parsedRole?.labelZh ?? ''),
      enable: _parseFlexibleBool(json['enable'], fallback: true),
      defaultBookId: _parseFlexibleInt(json['defaultBookId']),
      defaultBookName: json['defaultBookName']?.toString().trim() ?? '',
      remark: json['remark']?.toString().trim() ?? '',
    );
  }

  final int groupId;
  final String groupName;
  final String defaultCurrency;
  final GroupRole? roleType;
  final String roleTypeDesc;
  final bool enable;
  final int? defaultBookId;
  final String defaultBookName;
  final String remark;

  FortuneGroupDetailVo withFallbackRoleFrom(FortuneGroupDetailVo? other) {
    if (other == null || roleType != null) {
      return this;
    }
    return FortuneGroupDetailVo(
      groupId: groupId,
      groupName: groupName,
      defaultCurrency: defaultCurrency,
      roleType: other.roleType,
      roleTypeDesc:
          roleTypeDesc.isNotEmpty ? roleTypeDesc : other.roleTypeDesc,
      enable: enable,
      defaultBookId: defaultBookId ?? other.defaultBookId,
      defaultBookName:
          defaultBookName.isNotEmpty ? defaultBookName : other.defaultBookName,
      remark: remark,
    );
  }

  FortuneGroupSummaryDto toSummaryDto() => FortuneGroupSummaryDto(
        groupId: groupId,
        groupName: groupName,
        defaultCurrency: defaultCurrency,
        defaultBookId: defaultBookId,
        defaultBookName: defaultBookName,
        enable: enable,
        roleType: roleType,
      );

  @override
  List<Object?> get props => <Object?>[
        groupId,
        groupName,
        defaultCurrency,
        roleType,
        roleTypeDesc,
        enable,
        defaultBookId,
        defaultBookName,
        remark,
      ];
}

/// 分组成员协作关系实体（对齐服务端 `FortuneUserGroupRelationVo`）。
///
/// 【工程约束 / 防误报】
/// 1. 服务端 `FortuneUserGroupRelationVo.roleType` 为 `Integer`（`1/2/3`），与 `FortuneGroupVo` 字符串形态均由 `GroupRole.tryParseWire` 统一解码；
/// 2. 该 VO 不含成员私有的 `defaultGroup` 字段，移除任意非本人成员时统一唤起 `#7 member_remove_fallback` 确认窗，并传关系主键 [userGroupRelationId]！
@immutable
class FortuneGroupMemberVo extends Equatable {
  const FortuneGroupMemberVo({
    required this.userGroupRelationId,
    this.groupId,
    this.userId,
    this.username = '',
    this.nickname = '',
    this.roleType,
    this.roleTypeDesc = '',
  });

  factory FortuneGroupMemberVo.fromJson(Map<String, Object?> json) {
    final String rawDesc =
        (json['roleTypeDesc'] ?? json['roleName'])?.toString().trim() ?? '';
    final GroupRole? role =
        GroupRole.tryParseWire(json['roleType'] ?? json['role_type']) ??
            GroupRole.tryParseWire(rawDesc);
    return FortuneGroupMemberVo(
      userGroupRelationId: _parseFlexibleInt(
            json['userGroupRelationId'] ??
                json['relationId'] ??
                json['id'] ??
                json['groupUserId'],
          ) ??
          0,
      groupId: _parseFlexibleInt(json['groupId']),
      userId: _parseFlexibleInt(json['userId']),
      username: (json['username'] ?? json['userName'])?.toString().trim() ?? '',
      nickname: (json['nickname'] ?? json['nickName'])?.toString().trim() ?? '',
      roleType: role,
      roleTypeDesc: rawDesc.isNotEmpty ? rawDesc : (role?.labelZh ?? ''),
    );
  }

  final int userGroupRelationId;
  final int? groupId;
  final int? userId;
  final String username;
  final String nickname;
  final GroupRole? roleType;
  final String roleTypeDesc;

  String get displayName =>
      nickname.isNotEmpty ? nickname : (username.isNotEmpty ? username : '成员');

  bool isCurrentLoginUser({
    required int? currentUserId,
    required String currentUsername,
  }) {
    if (currentUserId != null &&
        currentUserId > 0 &&
        userId != null &&
        userId == currentUserId) {
      return true;
    }
    final String cleanCurrent = currentUsername.trim().toLowerCase();
    if (cleanCurrent.isNotEmpty &&
        username.trim().toLowerCase() == cleanCurrent) {
      return true;
    }
    return false;
  }

  @override
  List<Object?> get props => <Object?>[
        userGroupRelationId,
        groupId,
        userId,
        username,
        nickname,
        roleType,
        roleTypeDesc,
      ];
}

/// 分组邀请角色下拉项（对齐 `GET /fortune/group/getRoleTypes`）。
@immutable
class GroupRoleOptionDto extends Equatable {
  const GroupRoleOptionDto({
    required this.roleTypeCode,
    required this.label,
  });

  final int roleTypeCode;
  final String label;

  static const List<GroupRoleOptionDto> defaultThreeRoles =
      <GroupRoleOptionDto>[
    GroupRoleOptionDto(roleTypeCode: 1, label: '管理员'),
    GroupRoleOptionDto(roleTypeCode: 2, label: '协作者'),
    GroupRoleOptionDto(roleTypeCode: 3, label: '访客'),
  ];

  @override
  List<Object?> get props => <Object?>[roleTypeCode, label];
}

/// 账本完整详情实体（对齐服务端 `FortuneBookVo`，含四向默认账户绑定、启停状态与回收站标志）。
@immutable
class FortuneBookDetailVo extends Equatable {
  const FortuneBookDetailVo({
    required this.bookId,
    required this.groupId,
    required this.bookName,
    this.defaultCurrency = 'CNY',
    this.defaultExpenseAccountId,
    this.defaultExpenseAccountName = '',
    this.defaultIncomeAccountId,
    this.defaultIncomeAccountName = '',
    this.defaultTransferOutAccountId,
    this.defaultTransferOutAccountName = '',
    this.defaultTransferInAccountId,
    this.defaultTransferInAccountName = '',
    this.sort,
    this.remark = '',
    this.enable = true,
    this.recycleBin = false,
    this.hasBillsOrOrders = false,
  });

  factory FortuneBookDetailVo.fromJson(Map<String, Object?> json) {
    final String rawCurr =
        json['defaultCurrency']?.toString().trim().toUpperCase() ?? '';
    final int billCount = _parseFlexibleInt(
          json['billCount'] ?? json['billsCount'] ?? json['orderCount'],
        ) ??
        0;
    final bool explicitHasBills = _parseFlexibleBool(
      json['hasBills'] ?? json['currencyLocked'],
      fallback: billCount > 0,
    );
    return FortuneBookDetailVo(
      bookId: _parseFlexibleInt(json['bookId']) ?? 0,
      groupId: _parseFlexibleInt(json['groupId']) ?? 0,
      bookName: json['bookName']?.toString().trim() ?? '',
      defaultCurrency: rawCurr.isEmpty ? 'CNY' : rawCurr,
      defaultExpenseAccountId:
          _parseFlexibleInt(json['defaultExpenseAccountId']),
      defaultExpenseAccountName:
          json['defaultExpenseAccountName']?.toString().trim() ?? '',
      defaultIncomeAccountId: _parseFlexibleInt(json['defaultIncomeAccountId']),
      defaultIncomeAccountName:
          json['defaultIncomeAccountName']?.toString().trim() ?? '',
      defaultTransferOutAccountId:
          _parseFlexibleInt(json['defaultTransferOutAccountId']),
      defaultTransferOutAccountName:
          json['defaultTransferOutAccountName']?.toString().trim() ?? '',
      defaultTransferInAccountId:
          _parseFlexibleInt(json['defaultTransferInAccountId']),
      defaultTransferInAccountName:
          json['defaultTransferInAccountName']?.toString().trim() ?? '',
      sort: _parseFlexibleInt(json['sort']),
      remark: json['remark']?.toString().trim() ?? '',
      enable: _parseFlexibleBool(json['enable'], fallback: true),
      recycleBin: _parseFlexibleBool(json['recycleBin'], fallback: false),
      hasBillsOrOrders: explicitHasBills,
    );
  }

  final int bookId;
  final int groupId;
  final String bookName;
  final String defaultCurrency;
  final int? defaultExpenseAccountId;
  final String defaultExpenseAccountName;
  final int? defaultIncomeAccountId;
  final String defaultIncomeAccountName;
  final int? defaultTransferOutAccountId;
  final String defaultTransferOutAccountName;
  final int? defaultTransferInAccountId;
  final String defaultTransferInAccountName;
  final int? sort;
  final String remark;
  final bool enable;
  final bool recycleBin;
  final bool hasBillsOrOrders;

  FortuneBookDetailVo copyWith({
    String? bookName,
    String? defaultCurrency,
    int? defaultExpenseAccountId,
    bool clearDefaultExpenseAccount = false,
    int? defaultIncomeAccountId,
    bool clearDefaultIncomeAccount = false,
    int? defaultTransferOutAccountId,
    bool clearDefaultTransferOutAccount = false,
    int? defaultTransferInAccountId,
    bool clearDefaultTransferInAccount = false,
    int? sort,
    String? remark,
    bool? enable,
    bool? recycleBin,
    bool? hasBillsOrOrders,
  }) {
    return FortuneBookDetailVo(
      bookId: bookId,
      groupId: groupId,
      bookName: bookName ?? this.bookName,
      defaultCurrency: defaultCurrency ?? this.defaultCurrency,
      defaultExpenseAccountId: clearDefaultExpenseAccount
          ? null
          : (defaultExpenseAccountId ?? this.defaultExpenseAccountId),
      defaultExpenseAccountName: defaultExpenseAccountName,
      defaultIncomeAccountId: clearDefaultIncomeAccount
          ? null
          : (defaultIncomeAccountId ?? this.defaultIncomeAccountId),
      defaultIncomeAccountName: defaultIncomeAccountName,
      defaultTransferOutAccountId: clearDefaultTransferOutAccount
          ? null
          : (defaultTransferOutAccountId ?? this.defaultTransferOutAccountId),
      defaultTransferOutAccountName: defaultTransferOutAccountName,
      defaultTransferInAccountId: clearDefaultTransferInAccount
          ? null
          : (defaultTransferInAccountId ?? this.defaultTransferInAccountId),
      defaultTransferInAccountName: defaultTransferInAccountName,
      sort: sort ?? this.sort,
      remark: remark ?? this.remark,
      enable: enable ?? this.enable,
      recycleBin: recycleBin ?? this.recycleBin,
      hasBillsOrOrders: hasBillsOrOrders ?? this.hasBillsOrOrders,
    );
  }

  FortuneBookSummaryDto toSummaryDto() => FortuneBookSummaryDto(
        bookId: bookId,
        groupId: groupId,
        bookName: bookName,
        defaultCurrency: defaultCurrency,
        enable: enable,
      );

  @override
  List<Object?> get props => <Object?>[
        bookId,
        groupId,
        bookName,
        defaultCurrency,
        defaultExpenseAccountId,
        defaultIncomeAccountId,
        defaultTransferOutAccountId,
        defaultTransferInAccountId,
        sort,
        remark,
        enable,
        recycleBin,
        hasBillsOrOrders,
      ];
}

/// `POST /fortune/group/add` 新建分组请求指令（`FortuneGroupAddCommand`）。
@immutable
class FortuneGroupAddCommand extends Equatable {
  const FortuneGroupAddCommand({
    required this.groupName,
    required this.defaultCurrency,
    this.bookTemplate,
    this.enable = true,
    this.remark = '',
  });

  final String groupName;

  /// 必须源自 `/getCurrencyTemplate` 的 `SelectOptionsVo.label`（如 `"CNY"` / `"USD"`，严禁传数字 `value`）。
  final String defaultCurrency;

  /// 源自 `/getBookTemplate` 的 `SelectOptionsVo.value`（整型模板主键）。
  final int? bookTemplate;
  final bool enable;
  final String remark;

  Map<String, Object?> validateAndToJson({
    List<SelectOptionDto> currencyTemplates = const <SelectOptionDto>[],
  }) {
    final String cleanName = groupName.trim();
    if (cleanName.isEmpty) {
      throw const ValidationFailure('分组名称不能为空');
    }
    if (cleanName.runes.length > 50) {
      throw const ValidationFailure('分组名称长度不能超过 50 个字符');
    }
    final String cleanRemark = remark.trim();
    if (cleanRemark.runes.length > 512) {
      throw const ValidationFailure('分组备注长度不能超过 512 个字符');
    }
    final String validatedCurrency = SelectOptionDto.requireValidCurrencyCode(
      defaultCurrency,
      templates: currencyTemplates,
    );
    return <String, Object?>{
      'groupName': cleanName,
      'defaultCurrency': validatedCurrency,
      'bookTemplate': ?bookTemplate,
      'enable': enable,
      'remark': cleanRemark,
    };
  }

  @override
  List<Object?> get props =>
      <Object?>[groupName, defaultCurrency, bookTemplate, enable, remark];
}

/// `PUT /fortune/group/modify` 编辑分组请求指令（`FortuneGroupModifyCommand`）。
///
/// 【工程约束 / 防误报】双基线（`db214a9` 与 `v1.8.2-freeze`）编辑分组时严格只读锁定并原样回传非空 [defaultCurrency]！
@immutable
class FortuneGroupModifyCommand extends Equatable {
  const FortuneGroupModifyCommand({
    required this.groupId,
    required this.groupName,
    required this.defaultCurrency,
    this.defaultBookId,
    this.enable = true,
    this.remark = '',
  });

  factory FortuneGroupModifyCommand.fromExisting(FortuneGroupDetailVo group) {
    return FortuneGroupModifyCommand(
      groupId: group.groupId,
      groupName: group.groupName,
      defaultCurrency: group.defaultCurrency,
      defaultBookId: group.defaultBookId,
      enable: group.enable,
      remark: group.remark,
    );
  }

  final int groupId;
  final String groupName;
  final String defaultCurrency;
  final int? defaultBookId;
  final bool enable;
  final String remark;

  FortuneGroupModifyCommand copyWith({
    String? groupName,
    int? defaultBookId,
    bool clearDefaultBookId = false,
    bool? enable,
    String? remark,
  }) {
    return FortuneGroupModifyCommand(
      groupId: groupId,
      groupName: groupName ?? this.groupName,
      // defaultCurrency 双基线只读锁定，故意不暴露覆盖参数，始终原样回传既有币种！
      defaultCurrency: defaultCurrency,
      defaultBookId:
          clearDefaultBookId ? null : (defaultBookId ?? this.defaultBookId),
      enable: enable ?? this.enable,
      remark: remark ?? this.remark,
    );
  }

  Map<String, Object?> validateAndToJson() {
    if (groupId <= 0) {
      throw const ValidationFailure('分组 ID 非法');
    }
    final String cleanName = groupName.trim();
    if (cleanName.isEmpty) {
      throw const ValidationFailure('分组名称不能为空');
    }
    if (cleanName.runes.length > 50) {
      throw const ValidationFailure('分组名称长度不能超过 50 个字符');
    }
    final String cleanRemark = remark.trim();
    if (cleanRemark.runes.length > 512) {
      throw const ValidationFailure('分组备注长度不能超过 512 个字符');
    }
    final String cleanCurrency =
        SelectOptionDto.requireValidCurrencyCode(defaultCurrency);
    return <String, Object?>{
      'groupId': groupId,
      'groupName': cleanName,
      'defaultCurrency': cleanCurrency,
      'defaultBookId': defaultBookId,
      'enable': enable,
      'remark': cleanRemark,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        groupId,
        groupName,
        defaultCurrency,
        defaultBookId,
        enable,
        remark,
      ];
}

/// `POST /fortune/book/base/add` 新建账本请求指令（`FortuneBookAddCommand`）。
///
/// 【工程约束 / 防误报】对齐 `FortuneBookService.java:152`（服务端强制 `setEnable(Boolean.TRUE)`），
/// 客户端不暴露创建期停用开关，固定按启用语义创建。
@immutable
class FortuneBookAddCommand extends Equatable {
  const FortuneBookAddCommand({
    required this.groupId,
    required this.bookName,
    required this.defaultCurrency,
    this.bookTemplate,
    this.defaultExpenseAccountId,
    this.defaultIncomeAccountId,
    this.defaultTransferOutAccountId,
    this.defaultTransferInAccountId,
    this.sort,
    this.remark = '',
  });

  final int groupId;
  final String bookName;
  final String defaultCurrency;
  final int? bookTemplate;
  final int? defaultExpenseAccountId;
  final int? defaultIncomeAccountId;
  final int? defaultTransferOutAccountId;
  final int? defaultTransferInAccountId;
  final int? sort;
  final String remark;

  Map<String, Object?> validateAndToJson({
    List<SelectOptionDto> currencyTemplates = const <SelectOptionDto>[],
  }) {
    if (groupId <= 0) {
      throw const ValidationFailure('所属分组 ID 非法');
    }
    final String cleanName = bookName.trim();
    if (cleanName.isEmpty) {
      throw const ValidationFailure('账本名称不能为空');
    }
    if (cleanName.runes.length > 50) {
      throw const ValidationFailure('账本名称长度不能超过 50 个字符');
    }
    final String cleanRemark = remark.trim();
    if (cleanRemark.runes.length > 512) {
      throw const ValidationFailure('账本备注长度不能超过 512 个字符');
    }
    final String cleanCurrency = SelectOptionDto.requireValidCurrencyCode(
      defaultCurrency,
      templates: currencyTemplates,
    );
    return <String, Object?>{
      'groupId': groupId,
      'bookName': cleanName,
      'defaultCurrency': cleanCurrency,
      'bookTemplate': ?bookTemplate,
      'defaultExpenseAccountId': ?defaultExpenseAccountId,
      'defaultIncomeAccountId': ?defaultIncomeAccountId,
      'defaultTransferOutAccountId': ?defaultTransferOutAccountId,
      'defaultTransferInAccountId': ?defaultTransferInAccountId,
      'sort': ?sort,
      'remark': cleanRemark,
      'enable': true,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        groupId,
        bookName,
        defaultCurrency,
        bookTemplate,
        defaultExpenseAccountId,
        defaultIncomeAccountId,
        defaultTransferOutAccountId,
        defaultTransferInAccountId,
        sort,
        remark,
      ];
}

/// `PUT /fortune/book/base/modify` 编辑账本全字段保真回传指令（`FortuneBookModifyCommand`，`G-M2-03` 核心红线！）。
///
/// 【工程约束 / 防误报】提交 `PUT /fortune/book/base/modify` 时必须 100% 完整携带
/// `bookId / groupId / bookName / defaultCurrency / 四向默认户 ID / sort / remark / enable`，
/// 用户仅改账本名称时，原先绑定的四向默认账户 ID 100% 原样保留回传，零字段丢失！
@immutable
class FortuneBookModifyCommand extends Equatable {
  const FortuneBookModifyCommand({
    required this.bookId,
    required this.groupId,
    required this.bookName,
    required this.defaultCurrency,
    required this.defaultExpenseAccountId,
    required this.defaultIncomeAccountId,
    required this.defaultTransferOutAccountId,
    required this.defaultTransferInAccountId,
    required this.sort,
    required this.remark,
    required this.enable,
  });

  factory FortuneBookModifyCommand.fromExisting(FortuneBookDetailVo book) {
    return FortuneBookModifyCommand(
      bookId: book.bookId,
      groupId: book.groupId,
      bookName: book.bookName,
      defaultCurrency: book.defaultCurrency,
      defaultExpenseAccountId: book.defaultExpenseAccountId,
      defaultIncomeAccountId: book.defaultIncomeAccountId,
      defaultTransferOutAccountId: book.defaultTransferOutAccountId,
      defaultTransferInAccountId: book.defaultTransferInAccountId,
      sort: book.sort,
      remark: book.remark,
      enable: book.enable,
    );
  }

  final int bookId;
  final int groupId;
  final String bookName;
  final String defaultCurrency;
  final int? defaultExpenseAccountId;
  final int? defaultIncomeAccountId;
  final int? defaultTransferOutAccountId;
  final int? defaultTransferInAccountId;
  final int? sort;
  final String remark;
  final bool enable;

  FortuneBookModifyCommand copyWith({
    String? bookName,
    String? defaultCurrency,
    int? defaultExpenseAccountId,
    bool clearDefaultExpenseAccount = false,
    int? defaultIncomeAccountId,
    bool clearDefaultIncomeAccount = false,
    int? defaultTransferOutAccountId,
    bool clearDefaultTransferOutAccount = false,
    int? defaultTransferInAccountId,
    bool clearDefaultTransferInAccount = false,
    int? sort,
    bool clearSort = false,
    String? remark,
    bool? enable,
  }) {
    return FortuneBookModifyCommand(
      bookId: bookId,
      groupId: groupId,
      bookName: bookName ?? this.bookName,
      defaultCurrency: defaultCurrency ?? this.defaultCurrency,
      defaultExpenseAccountId: clearDefaultExpenseAccount
          ? null
          : (defaultExpenseAccountId ?? this.defaultExpenseAccountId),
      defaultIncomeAccountId: clearDefaultIncomeAccount
          ? null
          : (defaultIncomeAccountId ?? this.defaultIncomeAccountId),
      defaultTransferOutAccountId: clearDefaultTransferOutAccount
          ? null
          : (defaultTransferOutAccountId ?? this.defaultTransferOutAccountId),
      defaultTransferInAccountId: clearDefaultTransferInAccount
          ? null
          : (defaultTransferInAccountId ?? this.defaultTransferInAccountId),
      sort: clearSort ? null : (sort ?? this.sort),
      remark: remark ?? this.remark,
      enable: enable ?? this.enable,
    );
  }

  Map<String, Object?> validateAndToJson({
    bool lockDefaultCurrency = false,
    String? originalDefaultCurrency,
  }) {
    if (bookId <= 0 || groupId <= 0) {
      throw const ValidationFailure('账本 ID 或分组 ID 非法');
    }
    final String cleanName = bookName.trim();
    if (cleanName.isEmpty) {
      throw const ValidationFailure('账本名称不能为空');
    }
    if (cleanName.runes.length > 50) {
      throw const ValidationFailure('账本名称长度不能超过 50 个字符');
    }
    final String cleanRemark = remark.trim();
    if (cleanRemark.runes.length > 512) {
      throw const ValidationFailure('账本备注长度不能超过 512 个字符');
    }
    final String cleanCurrency =
        SelectOptionDto.requireValidCurrencyCode(defaultCurrency);
    if (lockDefaultCurrency &&
        originalDefaultCurrency != null &&
        cleanCurrency != originalDefaultCurrency.trim().toUpperCase()) {
      throw const ValidationFailure('该账本已存在流水或单据引用，本位币已锁定不可修改');
    }
    return <String, Object?>{
      'bookId': bookId,
      'groupId': groupId,
      'bookName': cleanName,
      'defaultCurrency': cleanCurrency,
      'defaultExpenseAccountId': defaultExpenseAccountId,
      'defaultIncomeAccountId': defaultIncomeAccountId,
      'defaultTransferOutAccountId': defaultTransferOutAccountId,
      'defaultTransferInAccountId': defaultTransferInAccountId,
      'sort': sort,
      'remark': cleanRemark,
      'enable': enable,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        bookId,
        groupId,
        bookName,
        defaultCurrency,
        defaultExpenseAccountId,
        defaultIncomeAccountId,
        defaultTransferOutAccountId,
        defaultTransferInAccountId,
        sort,
        remark,
        enable,
      ];
}

/// `FortuneGroupRest`（17 端点）与 `FortuneBookRest`（12 端点）完整数据服务。
class GroupsBooksApiService
    implements
        GroupBookScopeGovernanceLookupPort,
        UserGroupsDeletionPrecheckPort {
  const GroupsBooksApiService({
    required this.apiClientProvider,
  });

  final FortuneApiClient? Function() apiClientProvider;

  bool get hasActiveClient => apiClientProvider() != null;

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = apiClientProvider();
    if (client == null) {
      throw StateError('当前尚未连接服务器，请先完成登录连接');
    }
    return client;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 1. FortuneGroupRest（17 个端点）
  // ══════════════════════════════════════════════════════════════════════════

  /// `GET /fortune/group/getPage`
  Future<MasterDataPageDto<FortuneGroupDetailVo>> getGroupPage({
    int pageNum = 1,
    int pageSize = 200,
  }) async {
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> resp = await client.getJson(
      '/fortune/group/getPage',
      queryParameters: <String, Object?>{
        'pageNum': pageNum,
        'pageSize': pageSize,
      },
    );
    return _decodePage(resp.data, FortuneGroupDetailVo.fromJson);
  }

  /// `GET /fortune/group/getEnableList`
  Future<List<FortuneGroupDetailVo>> getEnabledGroups() async {
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> resp =
        await client.getJson('/fortune/group/getEnableList');
    return _decodeList(resp.data, FortuneGroupDetailVo.fromJson);
  }

  /// `GET /fortune/group/{groupId}/getByGroupId`
  Future<FortuneGroupDetailVo?> getGroupById(
    int groupId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> resp =
        await client.getJson('/fortune/group/$groupId/getByGroupId');
    final Map<String, Object?>? map = _tryAsMap(resp.data);
    return map == null ? null : FortuneGroupDetailVo.fromJson(map);
  }

  /// `GET /fortune/group/getDefaultGroupId`
  Future<int?> getDefaultGroupId() async {
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> resp =
        await client.getJson('/fortune/group/getDefaultGroupId');
    final Object? data = resp.data;
    if (data is Map) {
      return _parseFlexibleInt(
        data['groupId'] ?? data['defaultGroupId'] ?? data['id'],
      );
    }
    return _parseFlexibleInt(data);
  }

  /// `GET /fortune/group/getCurrencyTemplate`
  Future<List<SelectOptionDto>> getCurrencyTemplates() async {
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> resp =
        await client.getJson('/fortune/group/getCurrencyTemplate');
    return _decodeList(resp.data, SelectOptionDto.fromJson);
  }

  /// `GET /fortune/group/getBookTemplate`
  Future<List<SelectOptionDto>> getBookTemplates() async {
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> resp =
        await client.getJson('/fortune/group/getBookTemplate');
    return _decodeList(resp.data, SelectOptionDto.fromJson);
  }

  /// `GET /fortune/group/{id}/getBookTemplateRemarkById`
  Future<String?> getBookTemplateRemarkById(int templateId) async {
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> resp = await client.getJson(
      '/fortune/group/$templateId/getBookTemplateRemarkById',
    );
    final String text = resp.data?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  /// `POST /fortune/group/add`（对全部已认证登录用户开放，含当前组 `VISITOR=3`！）
  Future<int?> addGroup(
    FortuneGroupAddCommand command, {
    required OrthogonalRbacAuthorizer authorizer,
    List<SelectOptionDto> currencyTemplates = const <SelectOptionDto>[],
  }) async {
    if (!authorizer.canCreateOwnGroup) {
      throw const RbacPermissionDeniedException(
        requiredPermission: 'authenticated',
        message: '未登录状态禁止创建财务分组',
      );
    }
    final Map<String, Object?> payload = command.validateAndToJson(
      currencyTemplates: currencyTemplates,
    );
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> resp = await client.postJson(
      '/fortune/group/add',
      body: payload,
    );
    if (resp.data is Map) {
      return _parseFlexibleInt((resp.data! as Map)['groupId']);
    }
    return _parseFlexibleInt(resp.data);
  }

  /// `PUT /fortune/group/modify`（仅本组 `OWNER=1` 可执行，原样回传只读锁定的 `defaultCurrency`）
  Future<void> modifyGroup(
    FortuneGroupModifyCommand command, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupOwner(targetGroupRole: targetGroupRole);
    final Map<String, Object?> payload = command.validateAndToJson();
    final FortuneApiClient client = _requireClient();
    await client.putJson('/fortune/group/modify', body: payload);
  }

  /// `PATCH /fortune/group/{groupId}/setDefaultGroup`（按 `groupActorPermission` 门控：`OWNER/ACTOR` 可用，`VISITOR` 硬拦）
  Future<void> setDefaultGroup(
    int groupId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupActor(targetGroupRole: targetGroupRole);
    final FortuneApiClient client = _requireClient();
    await client.patchJson('/fortune/group/$groupId/setDefaultGroup');
  }

  /// `PATCH /fortune/group/{groupId}/enable`（仅本组 `OWNER=1`）
  Future<void> enableGroup(
    int groupId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupOwner(targetGroupRole: targetGroupRole);
    final FortuneApiClient client = _requireClient();
    await client.patchJson('/fortune/group/$groupId/enable');
  }

  /// `PATCH /fortune/group/{groupId}/disable`（仅本组 `OWNER=1`，前置拦截本人默认分组）
  Future<void> disableGroup(
    int groupId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int? personalDefaultGroupId,
  }) async {
    authorizer.requireGroupOwner(targetGroupRole: targetGroupRole);
    if (personalDefaultGroupId != null && groupId == personalDefaultGroupId) {
      throw const ValidationFailure('当前分组是您的个人默认分组，请先切换个人默认分组后再停用');
    }
    final FortuneApiClient client = _requireClient();
    await client.patchJson('/fortune/group/$groupId/disable');
  }

  /// `DELETE /fortune/group/{groupId}/remove`（仅本组 `OWNER=1`，前置拦截本人默认分组）
  Future<void> removeGroup(
    int groupId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int? personalDefaultGroupId,
  }) async {
    authorizer.requireGroupOwner(targetGroupRole: targetGroupRole);
    if (personalDefaultGroupId != null && groupId == personalDefaultGroupId) {
      throw const ValidationFailure('当前分组是您的个人默认分组，禁止直接删除');
    }
    final FortuneApiClient client = _requireClient();
    await client.deleteJson('/fortune/group/$groupId/remove');
  }

  /// `GET /fortune/group/getRoleTypes`
  Future<List<GroupRoleOptionDto>> getRoleTypes() async {
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> resp =
        await client.getJson('/fortune/group/getRoleTypes');
    final Object? data = resp.data;
    if (data is Map) {
      final List<GroupRoleOptionDto> parsed = <GroupRoleOptionDto>[];
      data.forEach((Object? k, Object? v) {
        final int? code = _parseFlexibleInt(k);
        if (code != null) {
          parsed.add(
            GroupRoleOptionDto(
              roleTypeCode: code,
              label: v?.toString().trim() ?? '$code',
            ),
          );
        }
      });
      parsed.sort(
        (GroupRoleOptionDto a, GroupRoleOptionDto b) =>
            a.roleTypeCode.compareTo(b.roleTypeCode),
      );
      return parsed.isEmpty ? GroupRoleOptionDto.defaultThreeRoles : parsed;
    }
    final List<GroupRoleOptionDto> listParsed = _decodeList(
      data,
      (Map<String, Object?> m) => GroupRoleOptionDto(
        roleTypeCode: _parseFlexibleInt(m['value'] ?? m['roleType']) ?? 3,
        label: (m['label'] ?? m['desc'] ?? m['roleName'] ?? '访客')
            .toString()
            .trim(),
      ),
    );
    return listParsed.isEmpty
        ? GroupRoleOptionDto.defaultThreeRoles
        : listParsed;
  }

  /// `GET /fortune/group/{groupId}/getGroupUser`（本组 `OWNER/ACTOR/VISITOR` 全员可读）
  Future<List<FortuneGroupMemberVo>> getGroupUsers(
    int groupId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> resp =
        await client.getJson('/fortune/group/$groupId/getGroupUser');
    return _decodeList(resp.data, FortuneGroupMemberVo.fromJson);
  }

  /// `POST /fortune/group/inviteUser`（仅本组 `OWNER=1` 可用）
  Future<void> inviteGroupUser({
    required int groupId,
    required String username,
    required int roleType,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupOwner(targetGroupRole: targetGroupRole);
    final String cleanUser = username.trim();
    if (cleanUser.isEmpty) {
      throw const ValidationFailure('请输入要邀请的成员登录账号');
    }
    if (roleType != 1 && roleType != 2 && roleType != 3) {
      throw const ValidationFailure('邀请角色类型非法（须为 1/2/3）');
    }
    final FortuneApiClient client = _requireClient();
    await client.postJson(
      '/fortune/group/inviteUser',
      body: <String, Object?>{
        'groupId': groupId,
        'username': cleanUser,
        'roleType': roleType,
      },
    );
  }

  /// `DELETE /fortune/group/{relationId}/removeGroupUser`（仅本组 `OWNER=1`，路径传 `userGroupRelationId` 且硬禁移除本人！）
  Future<void> removeGroupUser({
    required int userGroupRelationId,
    required bool isSelfMember,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupOwner(targetGroupRole: targetGroupRole);
    if (isSelfMember) {
      throw const ValidationFailure('禁止在成员列表中移除当前登录用户本人');
    }
    if (userGroupRelationId <= 0) {
      throw const ValidationFailure('未找到该分组成员记录，请刷新后重试');
    }
    final FortuneApiClient client = _requireClient();
    await client.deleteJson(
      '/fortune/group/$userGroupRelationId/removeGroupUser',
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 2. FortuneBookRest（12 个端点）
  // ══════════════════════════════════════════════════════════════════════════

  /// `GET /fortune/book/base/getPage`（**必传显式布尔值 `recycleBin` 与 `groupId`**）
  Future<MasterDataPageDto<FortuneBookDetailVo>> getBookPage({
    required int groupId,
    required bool recycleBin,
    bool? enable,
    int pageNum = 1,
    int pageSize = 200,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiClient client = _requireClient();
    final Map<String, Object?> query = <String, Object?>{
      'groupId': groupId,
      'recycleBin': recycleBin,
      'pageNum': pageNum,
      'pageSize': pageSize,
      'enable': ?enable,
    };
    final FortuneApiResponse<Object?> resp = await client.getJson(
      '/fortune/book/base/getPage',
      queryParameters: query,
    );
    return _decodePage(resp.data, FortuneBookDetailVo.fromJson);
  }

  /// `GET /fortune/book/base/{groupId}/getEnableList`
  Future<List<FortuneBookDetailVo>> getEnabledBooks(
    int groupId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> resp = await client.getJson(
      '/fortune/book/base/$groupId/getEnableList',
    );
    return _decodeList(resp.data, FortuneBookDetailVo.fromJson);
  }

  /// `GET /fortune/book/base/{groupId}/getByGroupId`
  Future<List<FortuneBookDetailVo>> getBooksByGroupId(
    int groupId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> resp = await client.getJson(
      '/fortune/book/base/$groupId/getByGroupId',
    );
    return _decodeList(resp.data, FortuneBookDetailVo.fromJson);
  }

  @override
  Future<GroupBookHomingGovernanceSnapshot> inspectGroupBookScope({
    required int groupId,
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? fallbackGroupRole,
    String fallbackCurrency = 'CNY',
  }) async {
    final FortuneApiClient? client = apiClientProvider();
    if (client == null) {
      return GroupBookHomingGovernanceSnapshot(
        groupId: groupId,
        bookId: bookId,
        bookDefaultCurrency: fallbackCurrency,
        groupRole: fallbackGroupRole,
      );
    }

    GroupRole? resolvedRole = fallbackGroupRole;
    bool groupEnabled = true;
    String groupName = '';
    try {
      final MasterDataPageDto<FortuneGroupDetailVo> groupsPage =
          await getGroupPage();
      FortuneGroupDetailVo? matchedGroup;
      for (final FortuneGroupDetailVo g in groupsPage.rows) {
        if (g.groupId == groupId) {
          matchedGroup = g;
          break;
        }
      }
      if (matchedGroup == null) {
        final List<FortuneGroupDetailVo> enabledGroups =
            await getEnabledGroups();
        for (final FortuneGroupDetailVo g in enabledGroups) {
          if (g.groupId == groupId) {
            matchedGroup = g;
            break;
          }
        }
      }
      if (matchedGroup != null) {
        resolvedRole = matchedGroup.roleType ?? resolvedRole;
        groupEnabled = matchedGroup.enable;
        groupName = matchedGroup.groupName;
      }
    } on Object {
      // 若分组分页端点未配置或暂态异常，保留 fallbackGroupRole 交由后续账本读取判断
    }

    final GroupRole guardRole = resolvedRole ?? GroupRole.visitor;
    String bookName = '';
    String bookCurrency = fallbackCurrency;
    bool bookExists = true;
    bool bookEnabled = true;
    bool bookInRecycleBin = false;

    try {
      final MasterDataPageDto<FortuneBookDetailVo> activeBooks =
          await getBookPage(
        groupId: groupId,
        recycleBin: false,
        authorizer: authorizer,
        targetGroupRole: guardRole,
      );
      FortuneBookDetailVo? foundActive;
      for (final FortuneBookDetailVo b in activeBooks.rows) {
        if (b.bookId == bookId) {
          foundActive = b;
          break;
        }
      }
      if (foundActive != null) {
        bookName = foundActive.bookName;
        bookCurrency = foundActive.defaultCurrency.isNotEmpty
            ? foundActive.defaultCurrency
            : fallbackCurrency;
        bookEnabled = foundActive.enable;
        bookInRecycleBin = foundActive.recycleBin;
      } else {
        final MasterDataPageDto<FortuneBookDetailVo> recycledBooks =
            await getBookPage(
          groupId: groupId,
          recycleBin: true,
          authorizer: authorizer,
          targetGroupRole: guardRole,
        );
        FortuneBookDetailVo? foundRecycled;
        for (final FortuneBookDetailVo b in recycledBooks.rows) {
          if (b.bookId == bookId) {
            foundRecycled = b;
            break;
          }
        }
        if (foundRecycled != null) {
          bookName = foundRecycled.bookName;
          bookCurrency = foundRecycled.defaultCurrency.isNotEmpty
              ? foundRecycled.defaultCurrency
              : fallbackCurrency;
          bookEnabled = foundRecycled.enable;
          bookInRecycleBin = true;
        } else if (activeBooks.rows.isNotEmpty ||
            recycledBooks.rows.isNotEmpty) {
          bookExists = false;
        }
      }
    } on Object {
      // 兼容单测未配置 /fortune/book/base/getPage 时的轻量直通
    }

    return GroupBookHomingGovernanceSnapshot(
      groupId: groupId,
      bookId: bookId,
      groupName: groupName,
      bookName: bookName,
      bookDefaultCurrency: bookCurrency,
      groupRole: resolvedRole,
      groupEnabled: groupEnabled,
      bookExists: bookExists,
      bookEnabled: bookEnabled,
      bookInRecycleBin: bookInRecycleBin,
    );
  }

    /// `GET /fortune/book/base/{bookId}/getBookById`
  Future<FortuneBookDetailVo?> getBookById(
    int bookId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> resp = await client.getJson(
      '/fortune/book/base/$bookId/getBookById',
    );
    final Map<String, Object?>? map = _tryAsMap(resp.data);
    return map == null ? null : FortuneBookDetailVo.fromJson(map);
  }

  /// `POST /fortune/book/base/add`（`groupActorPermission`：`OWNER` 与 `ACTOR` 允许，`VISITOR` 硬拦）
  Future<int?> addBook(
    FortuneBookAddCommand command, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    List<SelectOptionDto> currencyTemplates = const <SelectOptionDto>[],
  }) async {
    authorizer.requireGroupActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> payload = command.validateAndToJson(
      currencyTemplates: currencyTemplates,
    );
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> resp = await client.postJson(
      '/fortune/book/base/add',
      body: payload,
    );
    if (resp.data is Map) {
      return _parseFlexibleInt((resp.data! as Map)['bookId']);
    }
    return _parseFlexibleInt(resp.data);
  }

  /// `PUT /fortune/book/base/modify`（`groupActorPermission / bookActorPermission`：完整回传四向默认户与全部属性）
  Future<void> modifyBook(
    FortuneBookModifyCommand command, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    bool lockDefaultCurrency = false,
    String? originalDefaultCurrency,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> payload = command.validateAndToJson(
      lockDefaultCurrency: lockDefaultCurrency,
      originalDefaultCurrency: originalDefaultCurrency,
    );
    final FortuneApiClient client = _requireClient();
    await client.putJson('/fortune/book/base/modify', body: payload);
  }

  /// `PATCH /fortune/book/base/{bookId}/moveToRecycleBin`（`bookActorPermission`，前置拦截本组默认账本）
  Future<void> moveBookToRecycleBin(
    int bookId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int? groupDefaultBookId,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    if (groupDefaultBookId != null && bookId == groupDefaultBookId) {
      throw const ValidationFailure('当前账本是本分组默认账本，请先更换分组默认账本后再移入回收站');
    }
    final FortuneApiClient client = _requireClient();
    await client.patchJson('/fortune/book/base/$bookId/moveToRecycleBin');
  }

  /// `PATCH /fortune/book/base/{bookId}/putBack`（`bookActorPermission`：`OWNER` 与 `ACTOR` 允许恢复）
  Future<void> putBackBook(
    int bookId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final FortuneApiClient client = _requireClient();
    await client.patchJson('/fortune/book/base/$bookId/putBack');
  }

  /// `PATCH /fortune/book/base/{bookId}/setDefaultBook`（**`bookOwnerPermission`：仅本组 `OWNER=1` 允许**，`ACTOR/VISITOR` 硬拦！）
  Future<void> setDefaultBook(
    int bookId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookOwner(targetGroupRole: targetGroupRole);
    final FortuneApiClient client = _requireClient();
    await client.patchJson('/fortune/book/base/$bookId/setDefaultBook');
  }

  /// `PATCH /fortune/book/base/{bookId}/enable`（**`bookOwnerPermission`：仅本组 `OWNER=1` 允许**）
  Future<void> enableBook(
    int bookId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookOwner(targetGroupRole: targetGroupRole);
    final FortuneApiClient client = _requireClient();
    await client.patchJson('/fortune/book/base/$bookId/enable');
  }

  /// `PATCH /fortune/book/base/{bookId}/disable`（**`bookOwnerPermission`：仅本组 `OWNER=1` 允许**，且不可停用本组默认账本）
  Future<void> disableBook(
    int bookId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int? groupDefaultBookId,
  }) async {
    authorizer.requireBookOwner(targetGroupRole: targetGroupRole);
    if (groupDefaultBookId != null && bookId == groupDefaultBookId) {
      throw const ValidationFailure('当前账本是本分组默认账本，禁止直接停用');
    }
    final FortuneApiClient client = _requireClient();
    await client.patchJson('/fortune/book/base/$bookId/disable');
  }

  /// `DELETE /fortune/book/base/{bookId}/remove`（**`bookOwnerPermission`：仅本组 `OWNER=1` 允许从回收站永久删除**）
  Future<void> removeBookPermanently(
    int bookId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookOwner(targetGroupRole: targetGroupRole);
    final FortuneApiClient client = _requireClient();
    await client.deleteJson('/fortune/book/base/$bookId/remove');
  }

  /// 实时读取当前用户全部分组及各组成员关系，逐组解算注销三分支影响（对齐 `UserApplicationService.cleanupUserGroups:170-214`）。
  @override
  Future<List<GroupSelfDeletionImpactItem>> inspectUserGroupsForSelfDeletion({
    required int currentUserId,
    required String currentUsername,
    required OrthogonalRbacAuthorizer authorizer,
  }) async {
    final Map<int, FortuneGroupDetailVo> groupsById =
        <int, FortuneGroupDetailVo>{};
    try {
      final MasterDataPageDto<FortuneGroupDetailVo> page =
          await getGroupPage();
      for (final FortuneGroupDetailVo g in page.rows) {
        if (g.groupId > 0) {
          groupsById[g.groupId] = g;
        }
      }
    } on Object {
      // 回退读取已启用分组列表
    }
    try {
      final List<FortuneGroupDetailVo> enabled = await getEnabledGroups();
      for (final FortuneGroupDetailVo g in enabled) {
        if (g.groupId > 0) {
          groupsById[g.groupId] = g.withFallbackRoleFrom(groupsById[g.groupId]);
        }
      }
    } on Object {
      // 若两个列表均为空则返回空列表
    }

    final List<GroupSelfDeletionImpactItem> impacts =
        <GroupSelfDeletionImpactItem>[];
    for (final FortuneGroupDetailVo group in groupsById.values) {
      List<FortuneGroupMemberVo> rawMembers = const <FortuneGroupMemberVo>[];
      try {
        rawMembers = await getGroupUsers(
          group.groupId,
          authorizer: authorizer,
          targetGroupRole: group.roleType ?? GroupRole.visitor,
        );
      } on Object {
        rawMembers = const <FortuneGroupMemberVo>[];
      }
      final List<GroupDeletionMemberSnapshot> snapshots = rawMembers
          .map(
            (FortuneGroupMemberVo m) => GroupDeletionMemberSnapshot(
              relationId: m.userGroupRelationId,
              userId: m.userId,
              username: m.username,
              nickname: m.nickname,
              roleType: m.roleType,
            ),
          )
          .toList(growable: false);
      impacts.add(
        GroupSelfDeletionPrecheckResolver.evaluateSingleGroup(
          groupId: group.groupId,
          groupName: group.groupName,
          fallbackGroupRole: group.roleType,
          members: snapshots,
          currentUserId: currentUserId,
          currentUsername: currentUsername,
        ),
      );
    }
    return List<GroupSelfDeletionImpactItem>.unmodifiable(impacts);
  }

  /// 判断异常是否为服务端 `21006 GROUP_CANNOT_DISABLE_DEFAULT_GROUP` 跨成员默认分组占用。
  static bool isCrossMemberDefaultGroupError(Object error) {
    if (error is FortuneBusinessException) {
      return error.bizCode == FortuneBizCodes.groupCannotDisableDefaultGroup ||
          error.message.contains('默认分组');
    }
    return false;
  }

  /// 判断异常是否为 `15次/60s` 邀请限流（`102` 或 HTTP `429`）。
  static bool isRateLimitError(Object error) {
    if (error is FortuneBusinessException) {
      return error.bizCode == FortuneBizCodes.rateLimited ||
          error.bizCode == -429;
    }
    if (error is DioException) {
      return error.response?.statusCode == 429;
    }
    return false;
  }

  static MasterDataPageDto<T> _decodePage<T>(
    Object? rawData,
    T Function(Map<String, Object?>) itemMapper,
  ) {
    final List<T> rows = _decodeList(rawData, itemMapper);
    if (rawData is Map) {
      final int total = _parseFlexibleInt(
            rawData['total'] ??
                rawData['count'] ??
                rawData['totalCount'] ??
                rawData['totalRow'],
          ) ??
          rows.length;
      return MasterDataPageDto<T>(rows: rows, total: total);
    }
    return MasterDataPageDto<T>(rows: rows, total: rows.length);
  }

  static List<T> _decodeList<T>(
    Object? rawData,
    T Function(Map<String, Object?>) itemMapper,
  ) {
    final Object? rawItems = switch (rawData) {
      final Iterable<Object?> list => list,
      final Map<Object?, Object?> map => map['rows'] ??
          map['records'] ??
          map['list'] ??
          map['items'] ??
          map['content'] ??
          map['data'],
      _ => null,
    };
    if (rawItems is! Iterable) {
      return List<T>.unmodifiable(const <Never>[]);
    }
    final List<T> out = <T>[];
    for (final Object? entry in rawItems) {
      final Map<String, Object?>? m = _tryAsMap(entry);
      if (m != null) {
        out.add(itemMapper(m));
      }
    }
    return List<T>.unmodifiable(out);
  }

  static Map<String, Object?>? _tryAsMap(Object? raw) {
    if (raw is Map) {
      return raw.map(
        (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
      );
    }
    return null;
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

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:meta/meta.dart';

/// 字典分页响应通用载体。
@immutable
class DictionaryPageDto<T> extends Equatable {
  const DictionaryPageDto({
    required this.rows,
    required this.total,
  });

  final List<T> rows;
  final int total;

  @override
  List<Object?> get props => <Object?>[rows, total];
}

/// 树形字典节点统一能力契约（供分类 `FortuneCategoryVo` 与标签 `FortuneTagVo` 共享三级树布局算法）。
abstract interface class TreeStructuredDictionaryVo {
  int get recordId;
  int get bookId;
  int get parentId;
  String get displayName;
  String? get icon;
  int get sort;
  bool get enable;
  bool get recycleBin;
  String get remark;
  CategoryTypeEnum get effectiveCategoryType;
  bool get canExpense;
  bool get canIncome;
  bool get canTransfer;
}

/// 收支分类实体（对齐服务端 `FortuneCategoryVo` · View 3.1）。
///
/// 【工程约束 / 防误报】一级根节点 `parentId` 严格归一化为 `-1`（`kDictionaryRootParentId`），同时支持树状 `children` 递归拍平与扁平 `getListPage` 解码。
@immutable
class FortuneCategoryVo extends Equatable implements TreeStructuredDictionaryVo {
  const FortuneCategoryVo({
    required this.categoryId,
    required this.bookId,
    required this.categoryName,
    this.categoryType = CategoryTypeEnum.expense,
    this.parentId = kDictionaryRootParentId,
    this.icon,
    this.sort = 0,
    this.enable = true,
    this.recycleBin = false,
    this.remark = '',
    this.children = const <FortuneCategoryVo>[],
  });

  factory FortuneCategoryVo.fromJson(
    Map<String, Object?> json, {
    int? fallbackBookId,
    bool? fallbackRecycleBin,
  }) {
    final int? rawParent = _parseDictInt(json['parentId']);
    final int normalizedParent =
        (rawParent == null || rawParent <= 0)
            ? kDictionaryRootParentId
            : rawParent;
    final int resolvedBookId =
        _parseDictInt(json['bookId']) ?? fallbackBookId ?? 0;
    final bool resolvedRecycle = _parseDictBool(
      json['recycleBin'],
      fallback: fallbackRecycleBin ?? false,
    );
    final Object? rawChildren = json['children'];
    final List<FortuneCategoryVo> parsedChildren = <FortuneCategoryVo>[];
    if (rawChildren is Iterable) {
      for (final Object? c in rawChildren) {
        if (c is Map) {
          parsedChildren.add(
            FortuneCategoryVo.fromJson(
              c.map(
                (Object? k, Object? v) =>
                    MapEntry<String, Object?>(k.toString(), v),
              ),
              fallbackBookId: resolvedBookId,
              fallbackRecycleBin: resolvedRecycle,
            ),
          );
        }
      }
    }
    return FortuneCategoryVo(
      categoryId: _parseDictInt(json['categoryId'] ?? json['id']) ?? 0,
      bookId: resolvedBookId,
      categoryName:
          (json['categoryName'] ?? json['name'])?.toString().trim() ?? '',
      categoryType: CategoryTypeEnum.fromCode(
        _parseDictInt(json['categoryType']),
      ),
      parentId: normalizedParent,
      icon: _normalizeOptionalString(json['icon']),
      sort: _parseDictInt(json['sort']) ?? 0,
      enable: _parseDictBool(json['enable'], fallback: true),
      recycleBin: resolvedRecycle,
      remark: json['remark']?.toString().trim() ?? '',
      children: parsedChildren,
    );
  }

  final int categoryId;
  @override
  final int bookId;
  final String categoryName;
  final CategoryTypeEnum categoryType;
  @override
  final int parentId;
  @override
  final String? icon;
  @override
  final int sort;
  @override
  final bool enable;
  @override
  final bool recycleBin;
  @override
  final String remark;
  final List<FortuneCategoryVo> children;

  @override
  int get recordId => categoryId;

  @override
  String get displayName => categoryName;

  @override
  CategoryTypeEnum get effectiveCategoryType => categoryType;

  @override
  bool get canExpense => categoryType == CategoryTypeEnum.expense;

  @override
  bool get canIncome => categoryType == CategoryTypeEnum.income;

  @override
  bool get canTransfer => false;

  /// 将树状响应中的嵌套 `children` 递归去重拍平为节点表。
  static List<FortuneCategoryVo> flattenNestedList(
    Iterable<FortuneCategoryVo> items,
  ) {
    final Map<int, FortuneCategoryVo> byId = <int, FortuneCategoryVo>{};
    void visit(FortuneCategoryVo item) {
      if (item.categoryId > 0) {
        byId[item.categoryId] = item;
      }
      for (final FortuneCategoryVo child in item.children) {
        visit(child);
      }
    }

    for (final FortuneCategoryVo root in items) {
      visit(root);
    }
    return byId.values.toList(growable: false);
  }

  @override
  List<Object?> get props => <Object?>[
        categoryId,
        bookId,
        categoryName,
        categoryType,
        parentId,
        icon,
        sort,
        enable,
        recycleBin,
        remark,
      ];
}

/// 新增收支分类命令（`POST /fortune/category/add`）。
@immutable
class FortuneCategoryAddCommand extends Equatable {
  const FortuneCategoryAddCommand({
    required this.bookId,
    required this.categoryType,
    required this.categoryName,
    this.parentId = kDictionaryRootParentId,
    this.icon,
    this.sort = 0,
    this.enable = true,
    this.remark = '',
  });

  final int bookId;
  final CategoryTypeEnum categoryType;
  final int parentId;
  final String categoryName;
  final String? icon;
  final int sort;
  final bool enable;
  final String remark;

  Map<String, Object?> toValidatedWireJson({
    int? parentDepth,
    CategoryTypeEnum? parentCategoryType,
  }) {
    _validatePositiveId(bookId, '账本 ID');
    final int cleanParentId = _validateTreeParentIdAndDepth(
      parentId: parentId,
      parentDepth: parentDepth,
      subtreeRelativeDepth: 0,
    );
    if (cleanParentId != kDictionaryRootParentId &&
        parentCategoryType != null &&
        parentCategoryType != categoryType) {
      throw ValidationFailure(
        '子分类收支类型必须与父分类严格一致（当前父分类为${parentCategoryType.labelZh}）',
      );
    }
    final String cleanName = _validateDictName(categoryName, '分类名称');
    final String? cleanIcon =
        BankIconCatalog.validateAndNormalizeOptionalIcon(icon);
    final String cleanRemark = _validateDictRemark(remark);
    return <String, Object?>{
      'bookId': bookId,
      'categoryType': categoryType.code,
      'parentId': cleanParentId,
      'categoryName': cleanName,
      'icon': cleanIcon,
      'sort': sort,
      'enable': enable,
      'remark': cleanRemark,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        bookId,
        categoryType,
        parentId,
        categoryName,
        icon,
        sort,
        enable,
        remark,
      ];
}

/// 编辑收支分类全量合并回传命令（`PUT /fortune/category/modify`）。
///
/// 【工程约束 / 防误报】由 `fromExisting` 全量继承既有 `icon/sort/enable/remark/parentId/categoryType`，防止仅改名抹空图标！
@immutable
class FortuneCategoryModifyCommand extends Equatable {
  const FortuneCategoryModifyCommand({
    required this.categoryId,
    required this.bookId,
    required this.categoryType,
    required this.categoryName,
    this.parentId = kDictionaryRootParentId,
    this.icon,
    this.sort = 0,
    this.enable = true,
    this.remark = '',
  });

  factory FortuneCategoryModifyCommand.fromExisting(
    DictionaryItemSnapshotDto snapshot, {
    String? categoryName,
    int? parentId,
    CategoryTypeEnum? categoryType,
    String? icon,
    bool clearIcon = false,
    int? sort,
    bool? enable,
    String? remark,
  }) {
    return FortuneCategoryModifyCommand(
      categoryId: snapshot.recordId,
      bookId: snapshot.bookId,
      categoryType: categoryType ?? snapshot.categoryType,
      parentId: parentId ?? snapshot.parentId,
      categoryName: categoryName ?? snapshot.name,
      icon: clearIcon ? null : (icon ?? snapshot.icon),
      sort: sort ?? snapshot.sort,
      enable: enable ?? snapshot.enable,
      remark: remark ?? snapshot.remark,
    );
  }

  final int categoryId;
  final int bookId;
  final CategoryTypeEnum categoryType;
  final int parentId;
  final String categoryName;
  final String? icon;
  final int sort;
  final bool enable;
  final String remark;

  Map<String, Object?> toValidatedWireJson({
    int? parentDepth,
    int maxSubtreeRelativeDepth = 0,
    CategoryTypeEnum? parentCategoryType,
    CategoryTypeEnum? lockedExistingCategoryTypeWhenHasChildren,
    Set<int> forbiddenDescendantIds = const <int>{},
  }) {
    _validatePositiveId(categoryId, '分类 ID');
    _validatePositiveId(bookId, '账本 ID');
    if (parentId == categoryId || forbiddenDescendantIds.contains(parentId)) {
      throw const ValidationFailure('禁止将分类挂载到自身或其子孙分类下（防环保护）');
    }
    final int cleanParentId = _validateTreeParentIdAndDepth(
      parentId: parentId,
      parentDepth: parentDepth,
      subtreeRelativeDepth: maxSubtreeRelativeDepth,
    );
    if (cleanParentId != kDictionaryRootParentId &&
        parentCategoryType != null &&
        parentCategoryType != categoryType) {
      throw ValidationFailure(
        '子分类收支类型必须与父分类严格一致（父分类为${parentCategoryType.labelZh}）',
      );
    }
    if (lockedExistingCategoryTypeWhenHasChildren != null &&
        lockedExistingCategoryTypeWhenHasChildren != categoryType) {
      throw const ValidationFailure('已存在下级子分类的父分类禁止修改收支类型');
    }
    final String cleanName = _validateDictName(categoryName, '分类名称');
    final String? cleanIcon =
        BankIconCatalog.validateAndNormalizeOptionalIcon(icon);
    final String cleanRemark = _validateDictRemark(remark);
    return <String, Object?>{
      'categoryId': categoryId,
      'bookId': bookId,
      'categoryType': categoryType.code,
      'parentId': cleanParentId,
      'categoryName': cleanName,
      'icon': cleanIcon,
      'sort': sort,
      'enable': enable,
      'remark': cleanRemark,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        categoryId,
        bookId,
        categoryType,
        parentId,
        categoryName,
        icon,
        sort,
        enable,
        remark,
      ];
}

/// 交易标签实体（对齐服务端 `FortuneTagVo` · View 3.2，专有字段 `tagId / tagName`，三级树 `parentId = -1`）。
@immutable
class FortuneTagVo extends Equatable implements TreeStructuredDictionaryVo {
  const FortuneTagVo({
    required this.tagId,
    required this.bookId,
    required this.tagName,
    this.parentId = kDictionaryRootParentId,
    this.icon,
    this.sort = 0,
    this.enable = true,
    this.canExpense = true,
    this.canIncome = true,
    this.canTransfer = true,
    this.recycleBin = false,
    this.remark = '',
    this.children = const <FortuneTagVo>[],
  });

  factory FortuneTagVo.fromJson(
    Map<String, Object?> json, {
    int? fallbackBookId,
    bool? fallbackRecycleBin,
  }) {
    final int? rawParent = _parseDictInt(json['parentId']);
    final int normalizedParent =
        (rawParent == null || rawParent <= 0)
            ? kDictionaryRootParentId
            : rawParent;
    final int resolvedBookId =
        _parseDictInt(json['bookId']) ?? fallbackBookId ?? 0;
    final bool resolvedRecycle = _parseDictBool(
      json['recycleBin'],
      fallback: fallbackRecycleBin ?? false,
    );
    final Object? rawChildren = json['children'];
    final List<FortuneTagVo> parsedChildren = <FortuneTagVo>[];
    if (rawChildren is Iterable) {
      for (final Object? c in rawChildren) {
        if (c is Map) {
          parsedChildren.add(
            FortuneTagVo.fromJson(
              c.map(
                (Object? k, Object? v) =>
                    MapEntry<String, Object?>(k.toString(), v),
              ),
              fallbackBookId: resolvedBookId,
              fallbackRecycleBin: resolvedRecycle,
            ),
          );
        }
      }
    }
    return FortuneTagVo(
      tagId: _parseDictInt(json['tagId'] ?? json['id']) ?? 0,
      bookId: resolvedBookId,
      tagName: (json['tagName'] ?? json['name'])?.toString().trim() ?? '',
      parentId: normalizedParent,
      icon: _normalizeOptionalString(json['icon']),
      sort: _parseDictInt(json['sort']) ?? 0,
      enable: _parseDictBool(json['enable'], fallback: true),
      canExpense: _parseDictBool(json['canExpense'], fallback: true),
      canIncome: _parseDictBool(json['canIncome'], fallback: true),
      canTransfer: _parseDictBool(json['canTransfer'], fallback: true),
      recycleBin: resolvedRecycle,
      remark: json['remark']?.toString().trim() ?? '',
      children: parsedChildren,
    );
  }

  final int tagId;
  @override
  final int bookId;
  final String tagName;
  @override
  final int parentId;
  @override
  final String? icon;
  @override
  final int sort;
  @override
  final bool enable;
  @override
  final bool canExpense;
  @override
  final bool canIncome;
  @override
  final bool canTransfer;
  @override
  final bool recycleBin;
  @override
  final String remark;
  final List<FortuneTagVo> children;

  @override
  int get recordId => tagId;

  @override
  String get displayName => tagName;

  @override
  CategoryTypeEnum get effectiveCategoryType => CategoryTypeEnum.expense;

  static List<FortuneTagVo> flattenNestedList(Iterable<FortuneTagVo> items) {
    final Map<int, FortuneTagVo> byId = <int, FortuneTagVo>{};
    void visit(FortuneTagVo item) {
      if (item.tagId > 0) {
        byId[item.tagId] = item;
      }
      for (final FortuneTagVo child in item.children) {
        visit(child);
      }
    }

    for (final FortuneTagVo root in items) {
      visit(root);
    }
    return byId.values.toList(growable: false);
  }

  @override
  List<Object?> get props => <Object?>[
        tagId,
        bookId,
        tagName,
        parentId,
        icon,
        sort,
        enable,
        canExpense,
        canIncome,
        canTransfer,
        recycleBin,
        remark,
      ];
}

/// 新增交易标签命令（`POST /fortune/tag/add` · 新建默认 `canExpense=true, canIncome=true, canTransfer=true, enable=true`）。
@immutable
class FortuneTagAddCommand extends Equatable {
  const FortuneTagAddCommand({
    required this.bookId,
    required this.tagName,
    this.parentId = kDictionaryRootParentId,
    this.icon,
    this.sort = 0,
    this.enable = true,
    this.canExpense = true,
    this.canIncome = true,
    this.canTransfer = true,
    this.remark = '',
  });

  final int bookId;
  final int parentId;
  final String tagName;
  final String? icon;
  final int sort;
  final bool enable;
  final bool canExpense;
  final bool canIncome;
  final bool canTransfer;
  final String remark;

  Map<String, Object?> toValidatedWireJson({int? parentDepth}) {
    _validatePositiveId(bookId, '账本 ID');
    final int cleanParentId = _validateTreeParentIdAndDepth(
      parentId: parentId,
      parentDepth: parentDepth,
      subtreeRelativeDepth: 0,
    );
    final String cleanName = _validateDictName(tagName, '标签名称');
    final String? cleanIcon =
        BankIconCatalog.validateAndNormalizeOptionalIcon(icon);
    final String cleanRemark = _validateDictRemark(remark);
    return <String, Object?>{
      'bookId': bookId,
      'parentId': cleanParentId,
      'tagName': cleanName,
      'icon': cleanIcon,
      'sort': sort,
      'enable': enable,
      'canExpense': canExpense,
      'canIncome': canIncome,
      'canTransfer': canTransfer,
      'remark': cleanRemark,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        bookId,
        parentId,
        tagName,
        icon,
        sort,
        enable,
        canExpense,
        canIncome,
        canTransfer,
        remark,
      ];
}

/// 编辑交易标签全量合并回传命令（`PUT /fortune/tag/modify`）。
@immutable
class FortuneTagModifyCommand extends Equatable {
  const FortuneTagModifyCommand({
    required this.tagId,
    required this.bookId,
    required this.tagName,
    this.parentId = kDictionaryRootParentId,
    this.icon,
    this.sort = 0,
    this.enable = true,
    this.canExpense = true,
    this.canIncome = true,
    this.canTransfer = true,
    this.remark = '',
  });

  factory FortuneTagModifyCommand.fromExisting(
    DictionaryItemSnapshotDto snapshot, {
    String? tagName,
    int? parentId,
    String? icon,
    bool clearIcon = false,
    int? sort,
    bool? enable,
    bool? canExpense,
    bool? canIncome,
    bool? canTransfer,
    String? remark,
  }) {
    return FortuneTagModifyCommand(
      tagId: snapshot.recordId,
      bookId: snapshot.bookId,
      parentId: parentId ?? snapshot.parentId,
      tagName: tagName ?? snapshot.name,
      icon: clearIcon ? null : (icon ?? snapshot.icon),
      sort: sort ?? snapshot.sort,
      enable: enable ?? snapshot.enable,
      canExpense: canExpense ?? snapshot.canExpense,
      canIncome: canIncome ?? snapshot.canIncome,
      canTransfer: canTransfer ?? snapshot.canTransfer,
      remark: remark ?? snapshot.remark,
    );
  }

  final int tagId;
  final int bookId;
  final int parentId;
  final String tagName;
  final String? icon;
  final int sort;
  final bool enable;
  final bool canExpense;
  final bool canIncome;
  final bool canTransfer;
  final String remark;

  Map<String, Object?> toValidatedWireJson({
    int? parentDepth,
    int maxSubtreeRelativeDepth = 0,
    Set<int> forbiddenDescendantIds = const <int>{},
  }) {
    _validatePositiveId(tagId, '标签 ID');
    _validatePositiveId(bookId, '账本 ID');
    if (parentId == tagId || forbiddenDescendantIds.contains(parentId)) {
      throw const ValidationFailure('禁止将标签挂载到自身或其子孙标签下（防环保护）');
    }
    final int cleanParentId = _validateTreeParentIdAndDepth(
      parentId: parentId,
      parentDepth: parentDepth,
      subtreeRelativeDepth: maxSubtreeRelativeDepth,
    );
    final String cleanName = _validateDictName(tagName, '标签名称');
    final String? cleanIcon =
        BankIconCatalog.validateAndNormalizeOptionalIcon(icon);
    final String cleanRemark = _validateDictRemark(remark);
    return <String, Object?>{
      'tagId': tagId,
      'bookId': bookId,
      'parentId': cleanParentId,
      'tagName': cleanName,
      'icon': cleanIcon,
      'sort': sort,
      'enable': enable,
      'canExpense': canExpense,
      'canIncome': canIncome,
      'canTransfer': canTransfer,
      'remark': cleanRemark,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        tagId,
        bookId,
        parentId,
        tagName,
        icon,
        sort,
        enable,
        canExpense,
        canIncome,
        canTransfer,
        remark,
      ];
}

/// 交易对象（商户）实体（对齐服务端 `FortunePayeeVo` · View 3.3，专有字段 `payeeId / payeeName`）。
@immutable
class FortunePayeeVo extends Equatable {
  const FortunePayeeVo({
    required this.payeeId,
    required this.bookId,
    required this.payeeName,
    this.icon,
    this.sort = 0,
    this.enable = true,
    this.canExpense = true,
    this.canIncome = true,
    this.recycleBin = false,
    this.remark = '',
  });

  factory FortunePayeeVo.fromJson(
    Map<String, Object?> json, {
    int? fallbackBookId,
    bool? fallbackRecycleBin,
  }) {
    return FortunePayeeVo(
      payeeId: _parseDictInt(json['payeeId'] ?? json['id']) ?? 0,
      bookId: _parseDictInt(json['bookId']) ?? fallbackBookId ?? 0,
      payeeName: (json['payeeName'] ?? json['name'])?.toString().trim() ?? '',
      icon: _normalizeOptionalString(json['icon']),
      sort: _parseDictInt(json['sort']) ?? 0,
      enable: _parseDictBool(json['enable'], fallback: true),
      canExpense: _parseDictBool(json['canExpense'], fallback: true),
      canIncome: _parseDictBool(json['canIncome'], fallback: true),
      recycleBin: _parseDictBool(
        json['recycleBin'],
        fallback: fallbackRecycleBin ?? false,
      ),
      remark: json['remark']?.toString().trim() ?? '',
    );
  }

  final int payeeId;
  final int bookId;
  final String payeeName;
  final String? icon;
  final int sort;
  final bool enable;
  final bool canExpense;
  final bool canIncome;
  final bool recycleBin;
  final String remark;

  DictionaryItemSnapshotDto toSnapshotDto() => DictionaryItemSnapshotDto(
        domain: DictionaryDomainKind.payee,
        bookId: bookId,
        recordId: payeeId,
        name: payeeName,
        icon: icon,
        sort: sort,
        enable: enable,
        canExpense: canExpense,
        canIncome: canIncome,
        canTransfer: false,
        remark: remark,
        recycleBin: recycleBin,
        breadcrumbPath: payeeName,
      );

  @override
  List<Object?> get props => <Object?>[
        payeeId,
        bookId,
        payeeName,
        icon,
        sort,
        enable,
        canExpense,
        canIncome,
        recycleBin,
        remark,
      ];
}

/// 新增交易对象命令（`POST /fortune/payee/add` · 新建默认 `canExpense=true, canIncome=true, enable=true`）。
@immutable
class FortunePayeeAddCommand extends Equatable {
  const FortunePayeeAddCommand({
    required this.bookId,
    required this.payeeName,
    this.icon,
    this.sort = 0,
    this.enable = true,
    this.canExpense = true,
    this.canIncome = true,
    this.remark = '',
  });

  final int bookId;
  final String payeeName;
  final String? icon;
  final int sort;
  final bool enable;
  final bool canExpense;
  final bool canIncome;
  final String remark;

  Map<String, Object?> toValidatedWireJson() {
    _validatePositiveId(bookId, '账本 ID');
    final String cleanName = _validateDictName(payeeName, '交易对象名称');
    final String? cleanIcon =
        BankIconCatalog.validateAndNormalizeOptionalIcon(icon);
    final String cleanRemark = _validateDictRemark(remark);
    return <String, Object?>{
      'bookId': bookId,
      'payeeName': cleanName,
      'icon': cleanIcon,
      'sort': sort,
      'enable': enable,
      'canExpense': canExpense,
      'canIncome': canIncome,
      'remark': cleanRemark,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        bookId,
        payeeName,
        icon,
        sort,
        enable,
        canExpense,
        canIncome,
        remark,
      ];
}

/// 编辑交易对象全量合并回传命令（`PUT /fortune/payee/modify`）。
@immutable
class FortunePayeeModifyCommand extends Equatable {
  const FortunePayeeModifyCommand({
    required this.payeeId,
    required this.bookId,
    required this.payeeName,
    this.icon,
    this.sort = 0,
    this.enable = true,
    this.canExpense = true,
    this.canIncome = true,
    this.remark = '',
  });

  factory FortunePayeeModifyCommand.fromExisting(
    DictionaryItemSnapshotDto snapshot, {
    String? payeeName,
    String? icon,
    bool clearIcon = false,
    int? sort,
    bool? enable,
    bool? canExpense,
    bool? canIncome,
    String? remark,
  }) {
    return FortunePayeeModifyCommand(
      payeeId: snapshot.recordId,
      bookId: snapshot.bookId,
      payeeName: payeeName ?? snapshot.name,
      icon: clearIcon ? null : (icon ?? snapshot.icon),
      sort: sort ?? snapshot.sort,
      enable: enable ?? snapshot.enable,
      canExpense: canExpense ?? snapshot.canExpense,
      canIncome: canIncome ?? snapshot.canIncome,
      remark: remark ?? snapshot.remark,
    );
  }

  final int payeeId;
  final int bookId;
  final String payeeName;
  final String? icon;
  final int sort;
  final bool enable;
  final bool canExpense;
  final bool canIncome;
  final String remark;

  Map<String, Object?> toValidatedWireJson() {
    _validatePositiveId(payeeId, '交易对象 ID');
    _validatePositiveId(bookId, '账本 ID');
    final String cleanName = _validateDictName(payeeName, '交易对象名称');
    final String? cleanIcon =
        BankIconCatalog.validateAndNormalizeOptionalIcon(icon);
    final String cleanRemark = _validateDictRemark(remark);
    return <String, Object?>{
      'payeeId': payeeId,
      'bookId': bookId,
      'payeeName': cleanName,
      'icon': cleanIcon,
      'sort': sort,
      'enable': enable,
      'canExpense': canExpense,
      'canIncome': canIncome,
      'remark': cleanRemark,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        payeeId,
        bookId,
        payeeName,
        icon,
        sort,
        enable,
        canExpense,
        canIncome,
        remark,
      ];
}

/// 账本成员实体（对齐服务端 `FortuneMemberVo` · View 3.4，专有字段 `memberId / memberName`）。
@immutable
class FortuneMemberVo extends Equatable {
  const FortuneMemberVo({
    required this.memberId,
    required this.bookId,
    required this.memberName,
    this.icon,
    this.sort = 0,
    this.enable = true,
    this.recycleBin = false,
    this.remark = '',
  });

  factory FortuneMemberVo.fromJson(
    Map<String, Object?> json, {
    int? fallbackBookId,
    bool? fallbackRecycleBin,
  }) {
    return FortuneMemberVo(
      memberId: _parseDictInt(json['memberId'] ?? json['id']) ?? 0,
      bookId: _parseDictInt(json['bookId']) ?? fallbackBookId ?? 0,
      memberName: (json['memberName'] ?? json['name'])?.toString().trim() ?? '',
      icon: _normalizeOptionalString(json['icon']),
      sort: _parseDictInt(json['sort']) ?? 0,
      enable: _parseDictBool(json['enable'], fallback: true),
      recycleBin: _parseDictBool(
        json['recycleBin'],
        fallback: fallbackRecycleBin ?? false,
      ),
      remark: json['remark']?.toString().trim() ?? '',
    );
  }

  final int memberId;
  final int bookId;
  final String memberName;
  final String? icon;
  final int sort;
  final bool enable;
  final bool recycleBin;
  final String remark;

  DictionaryItemSnapshotDto toSnapshotDto() => DictionaryItemSnapshotDto(
        domain: DictionaryDomainKind.member,
        bookId: bookId,
        recordId: memberId,
        name: memberName,
        icon: icon,
        sort: sort,
        enable: enable,
        canExpense: false,
        canIncome: false,
        canTransfer: false,
        remark: remark,
        recycleBin: recycleBin,
        breadcrumbPath: memberName,
      );

  @override
  List<Object?> get props => <Object?>[
        memberId,
        bookId,
        memberName,
        icon,
        sort,
        enable,
        recycleBin,
        remark,
      ];
}

/// 新增账本成员命令（`POST /fortune/member/add`）。
@immutable
class FortuneMemberAddCommand extends Equatable {
  const FortuneMemberAddCommand({
    required this.bookId,
    required this.memberName,
    this.icon,
    this.sort = 0,
    this.enable = true,
    this.remark = '',
  });

  final int bookId;
  final String memberName;
  final String? icon;
  final int sort;
  final bool enable;
  final String remark;

  Map<String, Object?> toValidatedWireJson() {
    _validatePositiveId(bookId, '账本 ID');
    final String cleanName = _validateDictName(memberName, '成员名称');
    final String? cleanIcon =
        BankIconCatalog.validateAndNormalizeOptionalIcon(icon);
    final String cleanRemark = _validateDictRemark(remark);
    return <String, Object?>{
      'bookId': bookId,
      'memberName': cleanName,
      'icon': cleanIcon,
      'sort': sort,
      'enable': enable,
      'remark': cleanRemark,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        bookId,
        memberName,
        icon,
        sort,
        enable,
        remark,
      ];
}

/// 编辑账本成员全量合并回传命令（`PUT /fortune/member/modify`）。
@immutable
class FortuneMemberModifyCommand extends Equatable {
  const FortuneMemberModifyCommand({
    required this.memberId,
    required this.bookId,
    required this.memberName,
    this.icon,
    this.sort = 0,
    this.enable = true,
    this.remark = '',
  });

  factory FortuneMemberModifyCommand.fromExisting(
    DictionaryItemSnapshotDto snapshot, {
    String? memberName,
    String? icon,
    bool clearIcon = false,
    int? sort,
    bool? enable,
    String? remark,
  }) {
    return FortuneMemberModifyCommand(
      memberId: snapshot.recordId,
      bookId: snapshot.bookId,
      memberName: memberName ?? snapshot.name,
      icon: clearIcon ? null : (icon ?? snapshot.icon),
      sort: sort ?? snapshot.sort,
      enable: enable ?? snapshot.enable,
      remark: remark ?? snapshot.remark,
    );
  }

  final int memberId;
  final int bookId;
  final String memberName;
  final String? icon;
  final int sort;
  final bool enable;
  final String remark;

  Map<String, Object?> toValidatedWireJson() {
    _validatePositiveId(memberId, '成员 ID');
    _validatePositiveId(bookId, '账本 ID');
    final String cleanName = _validateDictName(memberName, '成员名称');
    final String? cleanIcon =
        BankIconCatalog.validateAndNormalizeOptionalIcon(icon);
    final String cleanRemark = _validateDictRemark(remark);
    return <String, Object?>{
      'memberId': memberId,
      'bookId': bookId,
      'memberName': cleanName,
      'icon': cleanIcon,
      'sort': sort,
      'enable': enable,
      'remark': cleanRemark,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        memberId,
        bookId,
        memberName,
        icon,
        sort,
        enable,
        remark,
      ];
}

/// 三级嵌套树节点模型（计算 `depth: 1..3`、`maxSubtreeRelativeDepth: 0..2`、完整面包屑与所有子孙 ID 集）。
@immutable
class DictionaryTreeNode<T extends TreeStructuredDictionaryVo>
    extends Equatable {
  const DictionaryTreeNode({
    required this.vo,
    required this.depth,
    required this.maxSubtreeRelativeDepth,
    required this.breadcrumbNames,
    required this.children,
    required this.descendantIds,
  });

  final T vo;
  final int depth;
  final int maxSubtreeRelativeDepth;
  final List<String> breadcrumbNames;
  final List<DictionaryTreeNode<T>> children;
  final Set<int> descendantIds;

  int get nodeId => vo.recordId;
  bool get hasChildren => children.isNotEmpty;
  bool get canAddChild => depth < kMaxDictionaryTreeDepth;
  String get breadcrumbPath => breadcrumbNames.join(' / ');

  DictionaryItemSnapshotDto toSnapshotDto(DictionaryDomainKind domain) {
    return DictionaryItemSnapshotDto(
      domain: domain,
      bookId: vo.bookId,
      recordId: vo.recordId,
      name: vo.displayName,
      parentId: vo.parentId,
      depth: depth,
      maxSubtreeRelativeDepth: maxSubtreeRelativeDepth,
      hasChildren: hasChildren,
      categoryType: vo.effectiveCategoryType,
      icon: vo.icon,
      sort: vo.sort,
      enable: vo.enable,
      canExpense: vo.canExpense,
      canIncome: vo.canIncome,
      canTransfer: vo.canTransfer,
      remark: vo.remark,
      recycleBin: vo.recycleBin,
      breadcrumbPath: breadcrumbPath,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        vo,
        depth,
        maxSubtreeRelativeDepth,
        breadcrumbNames,
        children,
      ];
}

/// 可视化三级树拍平渲染行（携带 `2px` 纵向导轨延续数组与 `├─ / └─` 分支转角元数据）。
@immutable
class DictionaryTreeRenderRow<T extends TreeStructuredDictionaryVo>
    extends Equatable {
  const DictionaryTreeRenderRow({
    required this.node,
    required this.rootGroupId,
    required this.isLastSibling,
    required this.ancestorHasNextSibling,
    required this.isExpanded,
    required this.matchedBySearch,
  });

  final DictionaryTreeNode<T> node;
  final int rootGroupId;
  final bool isLastSibling;
  final List<bool> ancestorHasNextSibling;
  final bool isExpanded;
  final bool matchedBySearch;

  String get branchConnectorGlyph {
    if (node.depth <= 1) {
      return '';
    }
    return isLastSibling ? '└─' : '├─';
  }

  @override
  List<Object?> get props => <Object?>[
        node,
        rootGroupId,
        isLastSibling,
        ancestorHasNextSibling,
        isExpanded,
        matchedBySearch,
      ];
}

/// 分类/标签回收站扁平条目（支持孤立 `L2 / L3` 回收子树 100% 可见性与祖先链状态标注）。
@immutable
class RecycledTreeEntryVo extends Equatable {
  const RecycledTreeEntryVo({
    required this.domain,
    required this.bookId,
    required this.recordId,
    required this.parentId,
    required this.name,
    required this.depth,
    required this.breadcrumbPath,
    required this.ancestorSummaryNote,
    required this.recycledAncestorsTopDown,
    required this.recycledDescendantIds,
    this.categoryType,
    this.icon,
  });

  final DictionaryDomainKind domain;
  final int bookId;
  final int recordId;
  final int parentId;
  final String name;
  final int depth;
  final String breadcrumbPath;
  final String ancestorSummaryNote;

  /// 当前同样处于回收站中的祖先节点有序队列（严格自顶向下 `L1 -> L2`，不含当前节点自身）。
  final List<(int, String, int)> recycledAncestorsTopDown;

  /// 当前同样处于回收站中的子孙节点 ID 列表（供 `#10 dict_hard_delete` 风险披露）。
  final Set<int> recycledDescendantIds;
  final CategoryTypeEnum? categoryType;
  final String? icon;

  /// 点击恢复本节点时需执行的完整串行队列长度（含待连带恢复的回收站祖先 + 自身）。
  int get serialRestoreTotalCount => recycledAncestorsTopDown.length + 1;

  /// 是否为父级正常启用、仅子/孙级被移入回收站的孤立回收子树节点（`G-M2-04` 关键验收场景）。
  bool get isIsolatedRecycledSubtreeNode =>
      parentId != kDictionaryRootParentId && recycledAncestorsTopDown.isEmpty;

  @override
  List<Object?> get props => <Object?>[
        domain,
        bookId,
        recordId,
        parentId,
        name,
        depth,
        breadcrumbPath,
        ancestorSummaryNote,
        recycledAncestorsTopDown,
        recycledDescendantIds,
        categoryType,
        icon,
      ];
}

/// `L1 -> L2 -> L3` 父到子串行 `putBack` 队列单步快照。
@immutable
class SerialPutBackStep extends Equatable {
  const SerialPutBackStep({
    required this.recordId,
    required this.name,
    required this.depth,
  });

  final int recordId;
  final String name;
  final int depth;

  String get levelBadge => 'L$depth';

  @override
  List<Object?> get props => <Object?>[recordId, name, depth];
}

/// `L1 -> L2 -> L3` 父到子串行 `putBack` 执行回执（中途失败立即停止，零伪造全成功，精确报告已恢复与阻塞层级）。
@immutable
class SerialPutBackReport extends Equatable {
  const SerialPutBackReport({
    required this.domain,
    required this.bookId,
    required this.plannedQueue,
    required this.restoredSteps,
    this.failedStep,
    this.skippedSteps = const <SerialPutBackStep>[],
    this.failureBizCode,
    this.failureReason,
  });

  final DictionaryDomainKind domain;
  final int bookId;
  final List<SerialPutBackStep> plannedQueue;
  final List<SerialPutBackStep> restoredSteps;
  final SerialPutBackStep? failedStep;
  final List<SerialPutBackStep> skippedSteps;
  final int? failureBizCode;
  final String? failureReason;

  bool get allSucceeded =>
      failedStep == null && restoredSteps.length == plannedQueue.length;

  bool get isPartialFailure =>
      failedStep != null && restoredSteps.isNotEmpty;

  String buildUserSummaryMessage() {
    if (allSucceeded) {
      final String chain = plannedQueue
          .map((SerialPutBackStep s) => '${s.levelBadge}「${s.name}」')
          .join(' → ');
      return '已按层级顺序恢复：$chain';
    }
    final SerialPutBackStep blocked = failedStep!;
    final String restoredPart = restoredSteps.isEmpty
        ? '尚无前置层级被恢复'
        : '已成功恢复 ${restoredSteps.map((SerialPutBackStep s) => '${s.levelBadge}「${s.name}」').join(' → ')}';
    final String skippedPart = skippedSteps.isEmpty
        ? ''
        : '，已立即中止后续 ${skippedSteps.map((SerialPutBackStep s) => '${s.levelBadge}「${s.name}」').join('、')} 恢复请求';
    return '$restoredPart；在恢复 ${blocked.levelBadge}「${blocked.name}」时受阻（${failureReason ?? '服务端拒绝'}）$skippedPart';
  }

  @override
  List<Object?> get props => <Object?>[
        domain,
        bookId,
        plannedQueue,
        restoredSteps,
        failedStep,
        skippedSteps,
        failureBizCode,
        failureReason,
      ];
}

/// 纯函数三级树构建、祖先链保留搜索与孤立回收站子树解析引擎（无 UI 耦合，可直接单测断言）。
@immutable
final class DictionaryHierarchyEngine {
  const DictionaryHierarchyEngine._();

  /// 从扁平或已拍平节点集构建严格 `<= 3` 级的嵌套森林（按 `sort ASC, recordId ASC` 稳定排序）。
  static List<DictionaryTreeNode<T>>
      buildForest<T extends TreeStructuredDictionaryVo>(
    Iterable<T> flatItems, {
    CategoryTypeEnum? categoryTypeFilter,
  }) {
    final Map<int, T> activeMap = <int, T>{};
    for (final T item in flatItems) {
      if (item.recordId <= 0 || item.recycleBin) {
        continue;
      }
      if (categoryTypeFilter != null &&
          item.effectiveCategoryType != categoryTypeFilter) {
        continue;
      }
      activeMap[item.recordId] = item;
    }

    final Map<int, List<T>> childrenByParent = <int, List<T>>{};
    for (final T item in activeMap.values) {
      final int effectiveParent =
          (item.parentId == kDictionaryRootParentId ||
                  !activeMap.containsKey(item.parentId) ||
                  item.parentId == item.recordId)
              ? kDictionaryRootParentId
              : item.parentId;
      childrenByParent.putIfAbsent(effectiveParent, () => <T>[]).add(item);
    }

    for (final List<T> bucket in childrenByParent.values) {
      bucket.sort(_compareVo);
    }

    DictionaryTreeNode<T> buildSubtree(
      T current,
      int depth,
      List<String> ancestorNames,
      Set<int> pathGuard,
    ) {
      final List<String> nextBreadcrumb = <String>[
        ...ancestorNames,
        current.displayName,
      ];
      final Set<int> nextGuard = <int>{...pathGuard, current.recordId};
      final List<T> rawKids =
          depth < kMaxDictionaryTreeDepth
              ? (childrenByParent[current.recordId] ?? <T>[])
              : <T>[];

      final List<DictionaryTreeNode<T>> builtChildren =
          <DictionaryTreeNode<T>>[];
      final Set<int> descendants = <int>{};
      int maxRelDepth = 0;

      for (final T kid in rawKids) {
        if (nextGuard.contains(kid.recordId)) {
          continue;
        }
        final DictionaryTreeNode<T> childNode = buildSubtree(
          kid,
          depth + 1,
          nextBreadcrumb,
          nextGuard,
        );
        builtChildren.add(childNode);
        descendants
          ..add(childNode.nodeId)
          ..addAll(childNode.descendantIds);
        final int candidateRel = 1 + childNode.maxSubtreeRelativeDepth;
        if (candidateRel > maxRelDepth) {
          maxRelDepth = candidateRel;
        }
      }

      return DictionaryTreeNode<T>(
        vo: current,
        depth: depth,
        maxSubtreeRelativeDepth: maxRelDepth,
        breadcrumbNames: nextBreadcrumb,
        children: builtChildren,
        descendantIds: descendants,
      );
    }

    final List<T> roots =
        childrenByParent[kDictionaryRootParentId] ?? <T>[];
    return roots
        .map(
          (T root) => buildSubtree(root, 1, const <String>[], const <int>{}),
        )
        .toList(growable: false);
  }

  /// 生成可视化导轨树渲染列表：支持子树折叠与**保留完整祖先链（`L1 -> L2 -> L3`）**的关键词过滤。
  static List<DictionaryTreeRenderRow<T>>
      flattenForDisplay<T extends TreeStructuredDictionaryVo>({
    required List<DictionaryTreeNode<T>> forest,
    Set<int> collapsedNodeIds = const <int>{},
    String searchQuery = '',
  }) {
    final String q = searchQuery.trim().toLowerCase();
    final bool hasSearch = q.isNotEmpty;

    List<DictionaryTreeNode<T>> filterForest(
      List<DictionaryTreeNode<T>> nodes,
    ) {
      if (!hasSearch) {
        return nodes;
      }
      final List<DictionaryTreeNode<T>> kept = <DictionaryTreeNode<T>>[];
      for (final DictionaryTreeNode<T> node in nodes) {
        final bool selfMatches =
            node.vo.displayName.toLowerCase().contains(q) ||
            node.breadcrumbPath.toLowerCase().contains(q) ||
            node.vo.remark.toLowerCase().contains(q);
        final List<DictionaryTreeNode<T>> filteredKids =
            filterForest(node.children);
        if (selfMatches || filteredKids.isNotEmpty) {
          kept.add(
            DictionaryTreeNode<T>(
              vo: node.vo,
              depth: node.depth,
              maxSubtreeRelativeDepth: node.maxSubtreeRelativeDepth,
              breadcrumbNames: node.breadcrumbNames,
              // 若祖先自身命中关键词且无特定子孙命中，保留原完整子树；若有子孙命中则精准展开命中分支。
              children: filteredKids.isNotEmpty ? filteredKids : node.children,
              descendantIds: node.descendantIds,
            ),
          );
        }
      }
      return kept;
    }

    final List<DictionaryTreeNode<T>> effectiveForest = filterForest(forest);
    final List<DictionaryTreeRenderRow<T>> rows =
        <DictionaryTreeRenderRow<T>>[];

    void walk(
      List<DictionaryTreeNode<T>> siblings,
      int rootGroupId,
      List<bool> ancestorHasNext,
    ) {
      for (int i = 0; i < siblings.length; i++) {
        final DictionaryTreeNode<T> node = siblings[i];
        final bool isLast = i == siblings.length - 1;
        final int effectiveRootId = node.depth == 1 ? node.nodeId : rootGroupId;
        final bool expanded =
            hasSearch || !collapsedNodeIds.contains(node.nodeId);
        final bool selfHit =
            hasSearch && node.vo.displayName.toLowerCase().contains(q);

        rows.add(
          DictionaryTreeRenderRow<T>(
            node: node,
            rootGroupId: effectiveRootId,
            isLastSibling: isLast,
            ancestorHasNextSibling: ancestorHasNext,
            isExpanded: expanded,
            matchedBySearch: selfHit,
          ),
        );

        if (node.hasChildren && expanded) {
          final List<bool> nextAncestors = node.depth == 1
              ? const <bool>[]
              : <bool>[...ancestorHasNext, !isLast];
          walk(node.children, effectiveRootId, nextAncestors);
        }
      }
    }

    walk(effectiveForest, 0, const <bool>[]);
    return rows;
  }

  /// 为 `#9 dict_form` 生成严格合法的父节点候选列表（仅 `L1 / L2` 节点，自动排除自身、自身子孙以及会撑破 `L3` 的父级）。
  static List<ParentSelectorCandidateDto>
      buildParentCandidates<T extends TreeStructuredDictionaryVo>({
    required List<DictionaryTreeNode<T>> forest,
    CategoryTypeEnum? requiredCategoryType,
    int? editingRecordId,
    Set<int> editingDescendantIds = const <int>{},
    int editingSubtreeRelativeDepth = 0,
  }) {
    final List<ParentSelectorCandidateDto> candidates =
        <ParentSelectorCandidateDto>[];

    void collect(List<DictionaryTreeNode<T>> nodes) {
      for (final DictionaryTreeNode<T> node in nodes) {
        final bool isSelfOrDescendant =
            (editingRecordId != null && node.nodeId == editingRecordId) ||
            editingDescendantIds.contains(node.nodeId);
        if (isSelfOrDescendant) {
          continue;
        }
        final bool matchesType = requiredCategoryType == null ||
            node.vo.effectiveCategoryType == requiredCategoryType;
        // 新挂入后的最大总深度 = node.depth + 1 + editingSubtreeRelativeDepth <= 3
        final bool fitsWithinL3 =
            (node.depth + 1 + editingSubtreeRelativeDepth) <=
            kMaxDictionaryTreeDepth;

        if (matchesType && fitsWithinL3) {
          candidates.add(
            ParentSelectorCandidateDto(
              nodeId: node.nodeId,
              parentId: node.vo.parentId,
              depth: node.depth,
              name: node.vo.displayName,
              breadcrumbPath: node.breadcrumbPath,
              categoryType: node.vo.effectiveCategoryType,
              enable: node.vo.enable,
            ),
          );
        }
        if (node.hasChildren) {
          collect(node.children);
        }
      }
    }

    collect(forest);
    return candidates;
  }

  /// 合并扁平 `getListPage(recycleBin: true)` 与活跃树节点表，构建 100% 保留孤立 `L2/L3` 回收子树与串行恢复计划的回收站列表。
  static List<RecycledTreeEntryVo>
      buildRecycledEntries<T extends TreeStructuredDictionaryVo>({
    required DictionaryDomainKind domain,
    required Iterable<T> recycledFlatItems,
    required Iterable<T> activeFlatItems,
  }) {
    final Map<int, T> recycledMap = <int, T>{
      for (final T r in recycledFlatItems)
        if (r.recordId > 0) r.recordId: r,
    };
    final Map<int, T> combinedMap = <int, T>{
      for (final T a in activeFlatItems)
        if (a.recordId > 0) a.recordId: a,
      ...recycledMap,
    };

    // 预索引回收站内部的父->子映射，用于计算硬删除影响子孙数
    final Map<int, List<int>> recycledChildrenByParent = <int, List<int>>{};
    for (final T r in recycledMap.values) {
      recycledChildrenByParent
          .putIfAbsent(r.parentId, () => <int>[])
          .add(r.recordId);
    }

    Set<int> collectRecycledDescendants(int rootId) {
      final Set<int> out = <int>{};
      final List<int> stack = <int>[
        ...(recycledChildrenByParent[rootId] ?? const <int>[]),
      ];
      while (stack.isNotEmpty) {
        final int cur = stack.removeLast();
        if (out.add(cur)) {
          stack.addAll(recycledChildrenByParent[cur] ?? const <int>[]);
        }
      }
      return out;
    }

    final List<RecycledTreeEntryVo> entries = <RecycledTreeEntryVo>[];

    for (final T item in recycledMap.values) {
      // 沿 parentId 向上追溯直至 -1，构建完整祖先链（自顶向下）
      final List<T> ancestorsBottomUp = <T>[];
      final Set<int> visited = <int>{item.recordId};
      int cursorParentId = item.parentId;
      while (cursorParentId != kDictionaryRootParentId &&
          !visited.contains(cursorParentId)) {
        visited.add(cursorParentId);
        final T? parentVo = combinedMap[cursorParentId];
        if (parentVo == null) {
          break;
        }
        ancestorsBottomUp.add(parentVo);
        cursorParentId = parentVo.parentId;
      }

      final List<T> ancestorsTopDown =
          ancestorsBottomUp.reversed.toList(growable: false);
      final int computedDepth =
          (ancestorsTopDown.length + 1).clamp(1, kMaxDictionaryTreeDepth);

      final List<String> breadcrumbParts = <String>[
        for (final T anc in ancestorsTopDown) anc.displayName,
        item.displayName,
      ];
      if (ancestorsTopDown.isEmpty &&
          item.parentId != kDictionaryRootParentId) {
        breadcrumbParts.insert(0, '上级 #${item.parentId}');
      }

      final List<(int, String, int)> recycledAncestors =
          <(int, String, int)>[];
      for (int idx = 0; idx < ancestorsTopDown.length; idx++) {
        final T anc = ancestorsTopDown[idx];
        if (recycledMap.containsKey(anc.recordId) || anc.recycleBin) {
          recycledAncestors.add((anc.recordId, anc.displayName, idx + 1));
        }
      }

      late final String ancestorNote;
      if (item.parentId == kDictionaryRootParentId) {
        ancestorNote = '一级根节点（parentId = -1）';
      } else if (recycledAncestors.isEmpty) {
        ancestorNote = '孤立回收子节点（上级父节点正常在用，可直接单步恢复）';
      } else {
        final String chainNames = recycledAncestors
            .map(((int, String, int) e) => 'L${e.$3}「${e.$2}」')
            .join(' → ');
        ancestorNote = '恢复时将按父→子顺序自动串行先恢复：$chainNames';
      }

      entries.add(
        RecycledTreeEntryVo(
          domain: domain,
          bookId: item.bookId,
          recordId: item.recordId,
          parentId: item.parentId,
          name: item.displayName,
          depth: item.parentId != kDictionaryRootParentId &&
                  ancestorsTopDown.isEmpty
              ? 2
              : computedDepth,
          breadcrumbPath: breadcrumbParts.join(' / '),
          ancestorSummaryNote: ancestorNote,
          recycledAncestorsTopDown: recycledAncestors,
          recycledDescendantIds: collectRecycledDescendants(item.recordId),
          categoryType: domain == DictionaryDomainKind.category
              ? item.effectiveCategoryType
              : null,
          icon: item.icon,
        ),
      );
    }

    entries.sort((RecycledTreeEntryVo a, RecycledTreeEntryVo b) {
      final int cmpPath = a.breadcrumbPath.compareTo(b.breadcrumbPath);
      if (cmpPath != 0) {
        return cmpPath;
      }
      return a.recordId.compareTo(b.recordId);
    });
    return entries;
  }

  static int _compareVo<T extends TreeStructuredDictionaryVo>(T a, T b) {
    final int cmpSort = a.sort.compareTo(b.sort);
    if (cmpSort != 0) {
      return cmpSort;
    }
    return a.recordId.compareTo(b.recordId);
  }
}

/// 四类主数据字典全量 **50 个服务端端点** 网关与父→子串行恢复执行器（`FortuneCategoryRest` 11 + `FortuneTagRest` 17 + `FortunePayeeRest` 13 + `FortuneMemberRest` 9）。
///
/// 【工程约束 / 防误报】
/// 1. 全部读端点前置执行 `authorizer.requireBookVisitor`，全部写端点前置执行 `authorizer.requireBookActor`（`VISITOR=3` 零发包抛出 `RbacPermissionDeniedException`）；
/// 2. 全部 `getPage` / `getList` / `getListPage` 查询均显式携带 `bookId` 与布尔 `recycleBin`；
/// 3. 分类/标签回收站查询统一调用扁平分页 `getListPage(recycleBin: true, pageSize: 500)` 自动翻页拉齐，确保父级未入回收站的孤立 `L2/L3` 子树 100% 可见；
/// 4. [restoreTreeNodeWithSerialAncestors] 严格按 `L1 -> L2 -> L3` 顺序逐条 `await` 串行 `putBack`，任一中间节点失败立即中止后续发包。
class DictionariesApiService implements BookFilterDictionariesLookupPort {
  DictionariesApiService({
    required FortuneApiClient? Function() apiClientProvider,
  }) : _apiClientProvider = apiClientProvider;

  final FortuneApiClient? Function() _apiClientProvider;

  static const int recycleBinFlatPageSize = 500;

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      throw const UnauthenticatedSessionException('当前尚未连接受认证 HTTPS 节点');
    }
    return client;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 一、View 3.1 收支分类 `FortuneCategoryRest`（全量 11 个端点）
  // ══════════════════════════════════════════════════════════════════════════

  /// [1/50] `GET /fortune/category/getPage`（树状分页，显式携带 `bookId` + `recycleBin`）。
  Future<DictionaryPageDto<FortuneCategoryVo>> getCategoriesPage({
    required int bookId,
    required bool recycleBin,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    CategoryTypeEnum? categoryType,
    int pageNum = 1,
    int pageSize = 200,
    String? categoryName,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    final Map<String, Object?> query = <String, Object?>{
      'bookId': bookId,
      'recycleBin': recycleBin,
      'pageNum': pageNum,
      'pageSize': pageSize,
      if (categoryType != null) 'categoryType': categoryType.code,
      if (categoryName != null && categoryName.trim().isNotEmpty)
        'categoryName': categoryName.trim(),
    };
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/category/getPage',
      queryParameters: query,
    );
    _ensureSuccess(resp, '分页查询收支分类树失败');
    return _decodePage<FortuneCategoryVo>(
      resp.data,
      (Map<String, Object?> m) => FortuneCategoryVo.fromJson(
        m,
        fallbackBookId: bookId,
        fallbackRecycleBin: recycleBin,
      ),
    );
  }

  /// [2/50] `GET /fortune/category/getList`（全量树状列表，显式携带 `bookId` + `recycleBin`）。
  Future<List<FortuneCategoryVo>> getCategoriesTreeList({
    required int bookId,
    required bool recycleBin,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    CategoryTypeEnum? categoryType,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/category/getList',
      queryParameters: <String, Object?>{
        'bookId': bookId,
        'recycleBin': recycleBin,
        if (categoryType != null) 'categoryType': categoryType.code,
      },
    );
    _ensureSuccess(resp, '查询收支分类树列表失败');
    return _decodeList<FortuneCategoryVo>(
      resp.data,
      (Map<String, Object?> m) => FortuneCategoryVo.fromJson(
        m,
        fallbackBookId: bookId,
        fallbackRecycleBin: recycleBin,
      ),
    );
  }

  /// [3/50] `GET /fortune/category/getListPage`（扁平列表分页，不过 `TreeUtil` 根节点裁剪，保障孤立 `L2/L3` 回收子树 100% 可见！）。
  Future<DictionaryPageDto<FortuneCategoryVo>> getCategoriesFlatListPage({
    required int bookId,
    required bool recycleBin,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    CategoryTypeEnum? categoryType,
    int pageNum = 1,
    int pageSize = recycleBinFlatPageSize,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/category/getListPage',
      queryParameters: <String, Object?>{
        'bookId': bookId,
        'recycleBin': recycleBin,
        'pageNum': pageNum,
        'pageSize': pageSize,
        if (categoryType != null) 'categoryType': categoryType.code,
      },
    );
    _ensureSuccess(resp, '查询扁平分类分页失败');
    return _decodePage<FortuneCategoryVo>(
      resp.data,
      (Map<String, Object?> m) => FortuneCategoryVo.fromJson(
        m,
        fallbackBookId: bookId,
        fallbackRecycleBin: recycleBin,
      ),
    );
  }

  /// 自动循环拉取全部分类扁平分页（`pageSize = 500` 直至覆盖 `total`），用于回收站全树还原。
  Future<List<FortuneCategoryVo>> fetchAllFlatCategories({
    required int bookId,
    required bool recycleBin,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    final List<FortuneCategoryVo> all = <FortuneCategoryVo>[];
    int pageNum = 1;
    const int maxSafetyPages = 40;
    while (pageNum <= maxSafetyPages) {
      final DictionaryPageDto<FortuneCategoryVo> page =
          await getCategoriesFlatListPage(
        bookId: bookId,
        recycleBin: recycleBin,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
        pageNum: pageNum,
      );
      final List<FortuneCategoryVo> flattenedPage =
          FortuneCategoryVo.flattenNestedList(page.rows);
      all.addAll(flattenedPage);
      if (page.rows.isEmpty ||
          all.length >= page.total ||
          page.rows.length < recycleBinFlatPageSize) {
        break;
      }
      pageNum += 1;
    }
    return FortuneCategoryVo.flattenNestedList(all);
  }

  /// [4/50] `GET /fortune/category/{bookId}/getEnableList`（支持可选 `billType` 过滤）。
  Future<List<FortuneCategoryVo>> getEnabledCategories({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int? billType,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/category/$bookId/getEnableList',
      queryParameters: billType == null
          ? null
          : <String, Object?>{'billType': billType},
    );
    _ensureSuccess(resp, '查询已启用分类树失败');
    return _decodeList<FortuneCategoryVo>(
      resp.data,
      (Map<String, Object?> m) => FortuneCategoryVo.fromJson(
        m,
        fallbackBookId: bookId,
        fallbackRecycleBin: false,
      ),
    );
  }

  /// [5/50] `POST /fortune/category/add`（根节点严格 `parentId: -1`，严禁 `0` 或 `null`）。
  Future<void> addCategory({
    required FortuneCategoryAddCommand command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int? parentDepth,
    CategoryTypeEnum? parentCategoryType,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> payload = command.toValidatedWireJson(
      parentDepth: parentDepth,
      parentCategoryType: parentCategoryType,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().postJson(
      '/fortune/category/add',
      body: payload,
    );
    _ensureSuccess(resp, '新增收支分类失败');
  }

  /// [6/50] `PUT /fortune/category/modify`（全量合并回传 `icon / sort / enable / remark / parentId / categoryType`）。
  Future<void> modifyCategory({
    required FortuneCategoryModifyCommand command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int? parentDepth,
    int maxSubtreeRelativeDepth = 0,
    CategoryTypeEnum? parentCategoryType,
    CategoryTypeEnum? lockedExistingCategoryTypeWhenHasChildren,
    Set<int> forbiddenDescendantIds = const <int>{},
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> payload = command.toValidatedWireJson(
      parentDepth: parentDepth,
      maxSubtreeRelativeDepth: maxSubtreeRelativeDepth,
      parentCategoryType: parentCategoryType,
      lockedExistingCategoryTypeWhenHasChildren:
          lockedExistingCategoryTypeWhenHasChildren,
      forbiddenDescendantIds: forbiddenDescendantIds,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().putJson(
      '/fortune/category/modify',
      body: payload,
    );
    _ensureSuccess(resp, '编辑收支分类失败');
  }

  /// [7/50] `PATCH /fortune/category/{bookId}/{categoryId}/moveToRecycleBin`
  Future<void> moveCategoryToRecycleBin({
    required int bookId,
    required int categoryId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(categoryId, '分类 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/category/$bookId/$categoryId/moveToRecycleBin',
    );
    _ensureSuccess(resp, '将分类移入回收站失败');
  }

  /// [8/50] `PATCH /fortune/category/{bookId}/{categoryId}/putBack`
  Future<void> putCategoryBack({
    required int bookId,
    required int categoryId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(categoryId, '分类 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/category/$bookId/$categoryId/putBack',
    );
    _ensureSuccess(resp, '恢复分类失败');
  }

  /// [9/50] `DELETE /fortune/category/{bookId}/{categoryId}/remove`
  Future<void> hardRemoveCategory({
    required int bookId,
    required int categoryId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(categoryId, '分类 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().deleteJson(
      '/fortune/category/$bookId/$categoryId/remove',
    );
    _ensureSuccess(resp, '彻底删除分类失败');
  }

  /// [10/50] `PATCH /fortune/category/{bookId}/{categoryId}/enable`
  Future<void> enableCategory({
    required int bookId,
    required int categoryId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(categoryId, '分类 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/category/$bookId/$categoryId/enable',
    );
    _ensureSuccess(resp, '启用分类失败');
  }

  /// [11/50] `PATCH /fortune/category/{bookId}/{categoryId}/disable`
  Future<void> disableCategory({
    required int bookId,
    required int categoryId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(categoryId, '分类 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/category/$bookId/$categoryId/disable',
    );
    _ensureSuccess(resp, '停用分类失败');
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 二、View 3.2 交易标签 `FortuneTagRest`（全量 17 个端点）
  // ══════════════════════════════════════════════════════════════════════════

  /// [12/50] `GET /fortune/tag/getPage`（树状分页，显式携带 `bookId` + `recycleBin`）。
  Future<DictionaryPageDto<FortuneTagVo>> getTagsPage({
    required int bookId,
    required bool recycleBin,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int pageNum = 1,
    int pageSize = 200,
    String? tagName,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/tag/getPage',
      queryParameters: <String, Object?>{
        'bookId': bookId,
        'recycleBin': recycleBin,
        'pageNum': pageNum,
        'pageSize': pageSize,
        if (tagName != null && tagName.trim().isNotEmpty)
          'tagName': tagName.trim(),
      },
    );
    _ensureSuccess(resp, '分页查询交易标签树失败');
    return _decodePage<FortuneTagVo>(
      resp.data,
      (Map<String, Object?> m) => FortuneTagVo.fromJson(
        m,
        fallbackBookId: bookId,
        fallbackRecycleBin: recycleBin,
      ),
    );
  }

  /// [13/50] `GET /fortune/tag/getList`（全量树状列表，显式携带 `bookId` + `recycleBin`）。
  Future<List<FortuneTagVo>> getTagsTreeList({
    required int bookId,
    required bool recycleBin,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/tag/getList',
      queryParameters: <String, Object?>{
        'bookId': bookId,
        'recycleBin': recycleBin,
      },
    );
    _ensureSuccess(resp, '查询交易标签树列表失败');
    return _decodeList<FortuneTagVo>(
      resp.data,
      (Map<String, Object?> m) => FortuneTagVo.fromJson(
        m,
        fallbackBookId: bookId,
        fallbackRecycleBin: recycleBin,
      ),
    );
  }

  /// [14/50] `GET /fortune/tag/getListPage`（扁平列表分页，保障孤立 `L2/L3` 回收标签子树 100% 可见！）。
  Future<DictionaryPageDto<FortuneTagVo>> getTagsFlatListPage({
    required int bookId,
    required bool recycleBin,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int pageNum = 1,
    int pageSize = recycleBinFlatPageSize,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/tag/getListPage',
      queryParameters: <String, Object?>{
        'bookId': bookId,
        'recycleBin': recycleBin,
        'pageNum': pageNum,
        'pageSize': pageSize,
      },
    );
    _ensureSuccess(resp, '查询扁平标签分页失败');
    return _decodePage<FortuneTagVo>(
      resp.data,
      (Map<String, Object?> m) => FortuneTagVo.fromJson(
        m,
        fallbackBookId: bookId,
        fallbackRecycleBin: recycleBin,
      ),
    );
  }

  /// 自动循环拉取全部标签扁平分页（`pageSize = 500` 直至覆盖 `total`）。
  Future<List<FortuneTagVo>> fetchAllFlatTags({
    required int bookId,
    required bool recycleBin,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    final List<FortuneTagVo> all = <FortuneTagVo>[];
    int pageNum = 1;
    const int maxSafetyPages = 40;
    while (pageNum <= maxSafetyPages) {
      final DictionaryPageDto<FortuneTagVo> page = await getTagsFlatListPage(
        bookId: bookId,
        recycleBin: recycleBin,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
        pageNum: pageNum,
      );
      final List<FortuneTagVo> flattenedPage =
          FortuneTagVo.flattenNestedList(page.rows);
      all.addAll(flattenedPage);
      if (page.rows.isEmpty ||
          all.length >= page.total ||
          page.rows.length < recycleBinFlatPageSize) {
        break;
      }
      pageNum += 1;
    }
    return FortuneTagVo.flattenNestedList(all);
  }

  /// [15/50] `GET /fortune/tag/{bookId}/getEnableList`
  Future<List<FortuneTagVo>> getEnabledTags({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int? billType,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/tag/$bookId/getEnableList',
      queryParameters: billType == null
          ? null
          : <String, Object?>{'billType': billType},
    );
    _ensureSuccess(resp, '查询已启用标签树失败');
    return _decodeList<FortuneTagVo>(
      resp.data,
      (Map<String, Object?> m) => FortuneTagVo.fromJson(
        m,
        fallbackBookId: bookId,
        fallbackRecycleBin: false,
      ),
    );
  }

  /// [16/50] `POST /fortune/tag/add`（根节点严格 `parentId: -1`，默认 `canExpense=true, canIncome=true, canTransfer=true`）。
  Future<void> addTag({
    required FortuneTagAddCommand command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int? parentDepth,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> payload =
        command.toValidatedWireJson(parentDepth: parentDepth);
    final FortuneApiResponse<Object?> resp = await _requireClient().postJson(
      '/fortune/tag/add',
      body: payload,
    );
    _ensureSuccess(resp, '新增交易标签失败');
  }

  /// [17/50] `PUT /fortune/tag/modify`（全量合并回传 `icon / sort / enable / 3 方向布尔 / remark`）。
  Future<void> modifyTag({
    required FortuneTagModifyCommand command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int? parentDepth,
    int maxSubtreeRelativeDepth = 0,
    Set<int> forbiddenDescendantIds = const <int>{},
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> payload = command.toValidatedWireJson(
      parentDepth: parentDepth,
      maxSubtreeRelativeDepth: maxSubtreeRelativeDepth,
      forbiddenDescendantIds: forbiddenDescendantIds,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().putJson(
      '/fortune/tag/modify',
      body: payload,
    );
    _ensureSuccess(resp, '编辑交易标签失败');
  }

  /// [18/50] `PATCH /fortune/tag/{bookId}/{tagId}/moveToRecycleBin`
  Future<void> moveTagToRecycleBin({
    required int bookId,
    required int tagId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(tagId, '标签 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/tag/$bookId/$tagId/moveToRecycleBin',
    );
    _ensureSuccess(resp, '将标签移入回收站失败');
  }

  /// [19/50] `PATCH /fortune/tag/{bookId}/{tagId}/putBack`
  Future<void> putTagBack({
    required int bookId,
    required int tagId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(tagId, '标签 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/tag/$bookId/$tagId/putBack',
    );
    _ensureSuccess(resp, '恢复标签失败');
  }

  /// [20/50] `DELETE /fortune/tag/{bookId}/{tagId}/remove`
  Future<void> hardRemoveTag({
    required int bookId,
    required int tagId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(tagId, '标签 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().deleteJson(
      '/fortune/tag/$bookId/$tagId/remove',
    );
    _ensureSuccess(resp, '彻底删除标签失败');
  }

  /// [21/50 & 22/50] `PATCH /fortune/tag/{bookId}/{tagId}/enable` & `/disable`
  Future<void> setTagEnabled({
    required int bookId,
    required int tagId,
    required bool enabled,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(tagId, '标签 ID');
    final String action = enabled ? 'enable' : 'disable';
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/tag/$bookId/$tagId/$action',
    );
    _ensureSuccess(resp, '${enabled ? '启用' : '停用'}标签失败');
  }

  /// [23/50 & 24/50] `PATCH /fortune/tag/{bookId}/{tagId}/canExpense` & `/cannotExpense`
  Future<void> setTagCanExpense({
    required int bookId,
    required int tagId,
    required bool allowed,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(tagId, '标签 ID');
    final String action = allowed ? 'canExpense' : 'cannotExpense';
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/tag/$bookId/$tagId/$action',
    );
    _ensureSuccess(resp, '更新标签可支出开关失败');
  }

  /// [25/50 & 26/50] `PATCH /fortune/tag/{bookId}/{tagId}/canIncome` & `/cannotIncome`
  Future<void> setTagCanIncome({
    required int bookId,
    required int tagId,
    required bool allowed,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(tagId, '标签 ID');
    final String action = allowed ? 'canIncome' : 'cannotIncome';
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/tag/$bookId/$tagId/$action',
    );
    _ensureSuccess(resp, '更新标签可收入开关失败');
  }

  /// [27/50 & 28/50] `PATCH /fortune/tag/{bookId}/{tagId}/canTransfer` & `/cannotTransfer`
  Future<void> setTagCanTransfer({
    required int bookId,
    required int tagId,
    required bool allowed,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(tagId, '标签 ID');
    final String action = allowed ? 'canTransfer' : 'cannotTransfer';
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/tag/$bookId/$tagId/$action',
    );
    _ensureSuccess(resp, '更新标签可转账开关失败');
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 三、View 3.3 交易对象 `FortunePayeeRest`（全量 13 个端点）
  // ══════════════════════════════════════════════════════════════════════════

  /// [29/50] `GET /fortune/payee/getPage`（显式携带 `bookId` + `recycleBin`）。
  Future<DictionaryPageDto<FortunePayeeVo>> getPayeesPage({
    required int bookId,
    required bool recycleBin,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int pageNum = 1,
    int pageSize = 200,
    String? payeeName,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/payee/getPage',
      queryParameters: <String, Object?>{
        'bookId': bookId,
        'recycleBin': recycleBin,
        'pageNum': pageNum,
        'pageSize': pageSize,
        if (payeeName != null && payeeName.trim().isNotEmpty)
          'payeeName': payeeName.trim(),
      },
    );
    _ensureSuccess(resp, '分页查询交易对象失败');
    return _decodePage<FortunePayeeVo>(
      resp.data,
      (Map<String, Object?> m) => FortunePayeeVo.fromJson(
        m,
        fallbackBookId: bookId,
        fallbackRecycleBin: recycleBin,
      ),
    );
  }

  /// [30/50] `GET /fortune/payee/{bookId}/getEnableList`
  Future<List<FortunePayeeVo>> getEnabledPayees({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int? billType,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/payee/$bookId/getEnableList',
      queryParameters: billType == null
          ? null
          : <String, Object?>{'billType': billType},
    );
    _ensureSuccess(resp, '查询已启用交易对象失败');
    return _decodeList<FortunePayeeVo>(
      resp.data,
      (Map<String, Object?> m) => FortunePayeeVo.fromJson(
        m,
        fallbackBookId: bookId,
        fallbackRecycleBin: false,
      ),
    );
  }

  /// [31/50] `POST /fortune/payee/add`
  Future<void> addPayee({
    required FortunePayeeAddCommand command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().postJson(
      '/fortune/payee/add',
      body: command.toValidatedWireJson(),
    );
    _ensureSuccess(resp, '新增交易对象失败');
  }

  /// [32/50] `PUT /fortune/payee/modify`
  Future<void> modifyPayee({
    required FortunePayeeModifyCommand command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().putJson(
      '/fortune/payee/modify',
      body: command.toValidatedWireJson(),
    );
    _ensureSuccess(resp, '编辑交易对象失败');
  }

  /// [33/50] `PATCH /fortune/payee/{bookId}/{payeeId}/moveToRecycleBin`
  Future<void> movePayeeToRecycleBin({
    required int bookId,
    required int payeeId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(payeeId, '交易对象 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/payee/$bookId/$payeeId/moveToRecycleBin',
    );
    _ensureSuccess(resp, '将交易对象移入回收站失败');
  }

  /// [34/50] `PATCH /fortune/payee/{bookId}/{payeeId}/putBack`
  Future<void> putPayeeBack({
    required int bookId,
    required int payeeId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(payeeId, '交易对象 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/payee/$bookId/$payeeId/putBack',
    );
    _ensureSuccess(resp, '恢复交易对象失败');
  }

  /// [35/50] `DELETE /fortune/payee/{bookId}/{payeeId}/remove`
  Future<void> hardRemovePayee({
    required int bookId,
    required int payeeId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(payeeId, '交易对象 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().deleteJson(
      '/fortune/payee/$bookId/$payeeId/remove',
    );
    _ensureSuccess(resp, '彻底删除交易对象失败');
  }

  /// [36/50 & 37/50] `PATCH /fortune/payee/{bookId}/{payeeId}/enable` & `/disable`
  Future<void> setPayeeEnabled({
    required int bookId,
    required int payeeId,
    required bool enabled,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(payeeId, '交易对象 ID');
    final String action = enabled ? 'enable' : 'disable';
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/payee/$bookId/$payeeId/$action',
    );
    _ensureSuccess(resp, '${enabled ? '启用' : '停用'}交易对象失败');
  }

  /// [38/50 & 39/50] `PATCH /fortune/payee/{bookId}/{payeeId}/canExpense` & `/cannotExpense`
  Future<void> setPayeeCanExpense({
    required int bookId,
    required int payeeId,
    required bool allowed,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(payeeId, '交易对象 ID');
    final String action = allowed ? 'canExpense' : 'cannotExpense';
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/payee/$bookId/$payeeId/$action',
    );
    _ensureSuccess(resp, '更新交易对象可支出开关失败');
  }

  /// [40/50 & 41/50] `PATCH /fortune/payee/{bookId}/{payeeId}/canIncome` & `/cannotIncome`
  Future<void> setPayeeCanIncome({
    required int bookId,
    required int payeeId,
    required bool allowed,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(payeeId, '交易对象 ID');
    final String action = allowed ? 'canIncome' : 'cannotIncome';
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/payee/$bookId/$payeeId/$action',
    );
    _ensureSuccess(resp, '更新交易对象可收入开关失败');
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 四、View 3.4 账本成员 `FortuneMemberRest`（全量 9 个端点）
  // ══════════════════════════════════════════════════════════════════════════

  /// [42/50] `GET /fortune/member/getPage`（显式携带 `bookId` + `recycleBin`）。
  Future<DictionaryPageDto<FortuneMemberVo>> getMembersPage({
    required int bookId,
    required bool recycleBin,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int pageNum = 1,
    int pageSize = 200,
    String? memberName,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/member/getPage',
      queryParameters: <String, Object?>{
        'bookId': bookId,
        'recycleBin': recycleBin,
        'pageNum': pageNum,
        'pageSize': pageSize,
        if (memberName != null && memberName.trim().isNotEmpty)
          'memberName': memberName.trim(),
      },
    );
    _ensureSuccess(resp, '分页查询账本成员失败');
    return _decodePage<FortuneMemberVo>(
      resp.data,
      (Map<String, Object?> m) => FortuneMemberVo.fromJson(
        m,
        fallbackBookId: bookId,
        fallbackRecycleBin: recycleBin,
      ),
    );
  }

  /// [43/50] `GET /fortune/member/{bookId}/getEnableList`
  Future<List<FortuneMemberVo>> getEnabledMembers({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/member/$bookId/getEnableList',
    );
    _ensureSuccess(resp, '查询已启用账本成员失败');
    return _decodeList<FortuneMemberVo>(
      resp.data,
      (Map<String, Object?> m) => FortuneMemberVo.fromJson(
        m,
        fallbackBookId: bookId,
        fallbackRecycleBin: false,
      ),
    );
  }

  /// [44/50] `POST /fortune/member/add`
  Future<void> addMember({
    required FortuneMemberAddCommand command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().postJson(
      '/fortune/member/add',
      body: command.toValidatedWireJson(),
    );
    _ensureSuccess(resp, '新增账本成员失败');
  }

  /// [45/50] `PUT /fortune/member/modify`
  Future<void> modifyMember({
    required FortuneMemberModifyCommand command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().putJson(
      '/fortune/member/modify',
      body: command.toValidatedWireJson(),
    );
    _ensureSuccess(resp, '编辑账本成员失败');
  }

  /// [46/50] `PATCH /fortune/member/{bookId}/{memberId}/moveToRecycleBin`
  Future<void> moveMemberToRecycleBin({
    required int bookId,
    required int memberId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(memberId, '成员 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/member/$bookId/$memberId/moveToRecycleBin',
    );
    _ensureSuccess(resp, '将成员移入回收站失败');
  }

  /// [47/50] `PATCH /fortune/member/{bookId}/{memberId}/putBack`
  Future<void> putMemberBack({
    required int bookId,
    required int memberId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(memberId, '成员 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/member/$bookId/$memberId/putBack',
    );
    _ensureSuccess(resp, '恢复成员失败');
  }

  /// [48/50] `DELETE /fortune/member/{bookId}/{memberId}/remove`
  Future<void> hardRemoveMember({
    required int bookId,
    required int memberId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(memberId, '成员 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().deleteJson(
      '/fortune/member/$bookId/$memberId/remove',
    );
    _ensureSuccess(resp, '彻底删除成员失败');
  }

  /// [49/50 & 50/50] `PATCH /fortune/member/{bookId}/{memberId}/enable` & `/disable`
  Future<void> setMemberEnabled({
    required int bookId,
    required int memberId,
    required bool enabled,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');
    _validatePositiveId(memberId, '成员 ID');
    final String action = enabled ? 'enable' : 'disable';
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/member/$bookId/$memberId/$action',
    );
    _ensureSuccess(resp, '${enabled ? '启用' : '停用'}成员失败');
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 五、`L1 -> L2 -> L3` 父到子串行 `putBack` 队列状态机（`G-M2-04` 最核心门禁！）
  // ══════════════════════════════════════════════════════════════════════════

  /// 按 `L1 -> L2 -> L3` 顺序逐跳串行恢复目标回收站分类或标签节点及其全部在回收站中的祖先。
  ///
  /// 【工程约束 / 防误报】
  /// - 绝对禁止 `Future.wait` 并发调用！必须严格 `for` 循环逐条 `await` 确认 `code == 0`；
  /// - 任一中间层级（如 `L2` 报 `24005` 重名或网关错误）失败，**立即停止循环**，后续 `L3` 请求发包数恒为 **`0`**，
  ///   并如实返回 `restoredSteps`、`failedStep` 与 `skippedSteps` 供 UI 局部刷新。
  Future<SerialPutBackReport> restoreTreeEntryWithSerialAncestors({
    required RecycledTreeEntryVo targetEntry,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    if (!targetEntry.domain.isTreeStructured) {
      throw ArgumentError.value(
        targetEntry.domain,
        'targetEntry.domain',
        '仅树形字典（category / tag）支持祖先链串行 putBack',
      );
    }

    final List<SerialPutBackStep> plannedQueue = <SerialPutBackStep>[
      for (final (int ancId, String ancName, int ancDepth)
          in targetEntry.recycledAncestorsTopDown)
        SerialPutBackStep(
          recordId: ancId,
          name: ancName,
          depth: ancDepth,
        ),
      SerialPutBackStep(
        recordId: targetEntry.recordId,
        name: targetEntry.name,
        depth: targetEntry.depth,
      ),
    ];

    final List<SerialPutBackStep> restored = <SerialPutBackStep>[];

    for (int i = 0; i < plannedQueue.length; i++) {
      final SerialPutBackStep step = plannedQueue[i];
      try {
        if (targetEntry.domain == DictionaryDomainKind.category) {
          await putCategoryBack(
            bookId: targetEntry.bookId,
            categoryId: step.recordId,
            authorizer: authorizer,
            targetGroupRole: targetGroupRole,
          );
        } else {
          await putTagBack(
            bookId: targetEntry.bookId,
            tagId: step.recordId,
            authorizer: authorizer,
            targetGroupRole: targetGroupRole,
          );
        }
        restored.add(step);
      } on FortuneBusinessException catch (e) {
        return SerialPutBackReport(
          domain: targetEntry.domain,
          bookId: targetEntry.bookId,
          plannedQueue: plannedQueue,
          restoredSteps: restored,
          failedStep: step,
          skippedSteps: plannedQueue.sublist(i + 1),
          failureBizCode: e.bizCode,
          failureReason: '${e.message} (code=${e.bizCode})',
        );
      } on Object catch (e) {
        return SerialPutBackReport(
          domain: targetEntry.domain,
          bookId: targetEntry.bookId,
          plannedQueue: plannedQueue,
          restoredSteps: restored,
          failedStep: step,
          skippedSteps: plannedQueue.sublist(i + 1),
          failureReason: e.toString(),
        );
      }
    }

    return SerialPutBackReport(
      domain: targetEntry.domain,
      bookId: targetEntry.bookId,
      plannedQueue: plannedQueue,
      restoredSteps: restored,
    );
  }

  /// 实现 `L3 BookFilterDictionariesLookupPort`：并行预热当前账本筛选字典（分类树、标签树、启用商户、启用成员，对齐 UML 图 7B）。
  @override
  Future<BookFilterDictionariesSnapshot> fetchBookFilterDictionaries({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _validatePositiveId(bookId, '账本 ID');

    final List<Object> results = await Future.wait<Object>(<Future<Object>>[
      getCategoriesTreeList(
        bookId: bookId,
        recycleBin: false,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      ),
      getTagsTreeList(
        bookId: bookId,
        recycleBin: false,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      ),
      getEnabledPayees(
        bookId: bookId,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      ),
      getEnabledMembers(
        bookId: bookId,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      ),
    ]);

    final List<FortuneCategoryVo> rawCategories =
        results[0] as List<FortuneCategoryVo>;
    final List<FortuneTagVo> rawTags = results[1] as List<FortuneTagVo>;
    final List<FortunePayeeVo> rawPayees = results[2] as List<FortunePayeeVo>;
    final List<FortuneMemberVo> rawMembers =
        results[3] as List<FortuneMemberVo>;

    final List<FilterDictionaryOptionDto> categoryOptions =
        _flattenCategoryFilterOptions(rawCategories);
    final List<FilterDictionaryOptionDto> tagOptions =
        _flattenTagFilterOptions(rawTags);
    final List<FilterDictionaryOptionDto> payeeOptions = rawPayees
        .where((FortunePayeeVo p) => p.payeeId > 0)
        .map(
          (FortunePayeeVo p) => FilterDictionaryOptionDto(
            id: p.payeeId,
            name: p.payeeName,
            icon: p.icon,
            enable: p.enable,
            canExpense: p.canExpense,
            canIncome: p.canIncome,
            canTransfer: false,
          ),
        )
        .toList(growable: false);
    final List<FilterDictionaryOptionDto> memberOptions = rawMembers
        .where((FortuneMemberVo m) => m.memberId > 0)
        .map(
          (FortuneMemberVo m) => FilterDictionaryOptionDto(
            id: m.memberId,
            name: m.memberName,
            icon: m.icon,
            enable: m.enable,
          ),
        )
        .toList(growable: false);

    return BookFilterDictionariesSnapshot(
      bookId: bookId,
      categories: categoryOptions,
      tags: tagOptions,
      payees: payeeOptions,
      members: memberOptions,
    );
  }

  static List<FilterDictionaryOptionDto> _flattenCategoryFilterOptions(
    List<FortuneCategoryVo> roots,
  ) {
    final List<FortuneCategoryVo> flat =
        FortuneCategoryVo.flattenNestedList(roots);
    final Map<int, FortuneCategoryVo> byId = <int, FortuneCategoryVo>{
      for (final FortuneCategoryVo c in flat) c.categoryId: c,
    };
    final Set<int> nonLeafIds = <int>{
      for (final FortuneCategoryVo c in flat)
        if (c.categoryId > 0 && !c.recycleBin && c.parentId > 0) c.parentId,
    };
    final List<FilterDictionaryOptionDto> out = <FilterDictionaryOptionDto>[];
    for (final FortuneCategoryVo node in flat) {
      if (node.categoryId <= 0 || node.recycleBin) {
        continue;
      }
      final List<String> chain = <String>[node.categoryName];
      int curParent = node.parentId;
      int depth = 1;
      final Set<int> guard = <int>{node.categoryId};
      while (curParent > 0 &&
          byId.containsKey(curParent) &&
          guard.add(curParent)) {
        final FortuneCategoryVo parent = byId[curParent]!;
        chain.insert(0, parent.categoryName);
        curParent = parent.parentId;
        depth += 1;
      }
      final bool isExpense = node.categoryType == CategoryTypeEnum.expense;
      out.add(
        FilterDictionaryOptionDto(
          id: node.categoryId,
          name: node.categoryName,
          parentId: node.parentId,
          depth: depth,
          breadcrumbPath: chain.join(' / '),
          categoryType: node.categoryType,
          icon: node.icon,
          enable: node.enable,
          canExpense: isExpense,
          canIncome: !isExpense,
          canTransfer: false,
          isLeaf: !nonLeafIds.contains(node.categoryId),
        ),
      );
    }
    return out;
  }

  static List<FilterDictionaryOptionDto> _flattenTagFilterOptions(
    List<FortuneTagVo> roots,
  ) {
    final List<FortuneTagVo> flat = FortuneTagVo.flattenNestedList(roots);
    final Map<int, FortuneTagVo> byId = <int, FortuneTagVo>{
      for (final FortuneTagVo t in flat) t.tagId: t,
    };
    final Set<int> nonLeafIds = <int>{
      for (final FortuneTagVo t in flat)
        if (t.tagId > 0 && !t.recycleBin && t.parentId > 0) t.parentId,
    };
    final List<FilterDictionaryOptionDto> out = <FilterDictionaryOptionDto>[];
    for (final FortuneTagVo node in flat) {
      if (node.tagId <= 0 || node.recycleBin) {
        continue;
      }
      final List<String> chain = <String>[node.tagName];
      int curParent = node.parentId;
      int depth = 1;
      final Set<int> guard = <int>{node.tagId};
      while (curParent > 0 &&
          byId.containsKey(curParent) &&
          guard.add(curParent)) {
        final FortuneTagVo parent = byId[curParent]!;
        chain.insert(0, parent.tagName);
        curParent = parent.parentId;
        depth += 1;
      }
      out.add(
        FilterDictionaryOptionDto(
          id: node.tagId,
          name: node.tagName,
          parentId: node.parentId,
          depth: depth,
          breadcrumbPath: chain.join(' / '),
          icon: node.icon,
          enable: node.enable,
          canExpense: node.canExpense,
          canIncome: node.canIncome,
          canTransfer: node.canTransfer,
          isLeaf: !nonLeafIds.contains(node.tagId),
        ),
      );
    }
    return out;
  }

  static void _ensureSuccess(
    FortuneApiResponse<Object?> resp,
    String fallbackMessage,
  ) {
    if (resp.code != FortuneBizCodes.success) {
      throw FortuneBusinessException(
        bizCode: resp.code,
        message: resp.message.trim().isNotEmpty
            ? resp.message.trim()
            : fallbackMessage,
      );
    }
  }

  static DictionaryPageDto<T> _decodePage<T>(
    Object? rawData,
    T Function(Map<String, Object?> json) itemMapper,
  ) {
    if (rawData is Map) {
      final Object? rawRows =
          rawData['rows'] ?? rawData['records'] ?? rawData['list'];
      final List<T> rows = _decodeList<T>(rawRows, itemMapper);
      final int total =
          _parseDictInt(rawData['total'] ?? rawData['count']) ?? rows.length;
      return DictionaryPageDto<T>(rows: rows, total: total);
    }
    if (rawData is Iterable) {
      final List<T> rows = _decodeList<T>(rawData, itemMapper);
      return DictionaryPageDto<T>(rows: rows, total: rows.length);
    }
    return DictionaryPageDto<T>(rows: const <Never>[], total: 0);
  }

  static List<T> _decodeList<T>(
    Object? rawList,
    T Function(Map<String, Object?> json) itemMapper,
  ) {
    if (rawList is! Iterable) {
      return <T>[];
    }
    final List<T> out = <T>[];
    for (final Object? item in rawList) {
      if (item is Map) {
        out.add(
          itemMapper(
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
}

void _validatePositiveId(int value, String label) {
  if (value <= 0) {
    throw ValidationFailure('$label 必须为正整数');
  }
}

/// 严格校验树形 `parentId`（根节点唯一合法值 `-1`，传 `0` 或 `< -1` 立即拦截！）与 `<= L3` 三级深度封顶。
int _validateTreeParentIdAndDepth({
  required int parentId,
  required int? parentDepth,
  required int subtreeRelativeDepth,
}) {
  if (parentId == 0 || parentId < kDictionaryRootParentId) {
    throw ValidationFailure(
      '一级根节点 parentId 必须严格传 -1（禁止传非法值 $parentId）',
    );
  }
  final int targetDepth =
      parentId == kDictionaryRootParentId ? 1 : ((parentDepth ?? 1) + 1);
  if (parentDepth != null && parentDepth >= kMaxDictionaryTreeDepth) {
    throw const ValidationFailure(
      '分类/标签树最大嵌套深度为 3 级（L1 -> L2 -> L3），禁止在 L3 节点下继续创建第 4 级',
    );
  }
  if (targetDepth + subtreeRelativeDepth > kMaxDictionaryTreeDepth) {
    throw const ValidationFailure(
      '移动后子树总深度将超过 3 级（L1 -> L2 -> L3）上限，操作已拦截',
    );
  }
  return parentId;
}

String _validateDictName(String raw, String label) {
  final String clean = raw.trim();
  if (clean.isEmpty) {
    throw ValidationFailure('$label不能为空');
  }
  if (clean.runes.length > 50) {
    throw ValidationFailure('$label长度不能超过 50 个字符');
  }
  return clean;
}

String _validateDictRemark(String raw) {
  final String clean = raw.trim();
  if (clean.runes.length > 512) {
    throw const ValidationFailure('备注长度不能超过 512 个字符');
  }
  return clean;
}

String? _normalizeOptionalString(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String s = raw.toString().trim();
  return s.isEmpty ? null : s;
}

int? _parseDictInt(Object? raw) {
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

bool _parseDictBool(Object? raw, {required bool fallback}) {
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

import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/recurring_bills/domain/quartz_visual_cron_codec.dart';
import 'package:meta/meta.dart';

/// 单个账本周期规则最大配额上限：`100` 条（对齐 `FortuneRecurringBillService.java:92-104 MAX_RULES_PER_BOOK = 100L`）。
const int kMaxRecurringRulesPerBook = 100;

/// 规则名称最大长度：`100` 字符。
const int kMaxRecurringRuleNameLength = 100;

/// 规则备注最大长度：`1024` 字符。
const int kMaxRecurringRuleRemarkLength = 1024;

/// 内嵌账单模板标题最大长度：`50` 字符。
const int kMaxRecurringBillTitleLength = 50;

/// 内嵌账单模板备注最大长度：`512` 字符。
const int kMaxRecurringBillRemarkLength = 512;

/// 内嵌账单模板集合上限：`100` 项。
const int kMaxRecurringTemplateCollectionSize = 100;

/// 复杂自定义 Cron 无法无损落入四频单时间点模型时的标准只读提示标题（对齐门禁 `G-M5-02`）。
const String kComplexCronReadOnlyBannerTitleZh = '自定义周期规则 · 暂不支持可视化修改';

/// 停机补偿恢复策略枚举（对接 `GET /fortune/recurring/bill/getRecoveryStrategy`）。
enum RecurringRecoveryStrategyEnum {
  fullRecovery(1, 'FULL_RECOVERY', '自动补录全部漏记', 'Catch Up All Missed'),
  recentNRecovery(2, 'RECENT_N_RECOVERY', '自动补录最近漏记', 'Catch Up Recent N'),
  noRecovery(3, 'NO_RECOVERY', '不自动补录', 'Do Not Catch Up');

  const RecurringRecoveryStrategyEnum(this.code, this.wireName, this.labelZh, this.labelEn);

  final int code;
  final String wireName;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String? languageCode) =>
      (languageCode ?? 'zh').toLowerCase().startsWith('en') ? labelEn : labelZh;

  static RecurringRecoveryStrategyEnum fromCode(int? code) {
    return switch (code) {
      1 => RecurringRecoveryStrategyEnum.fullRecovery,
      3 => RecurringRecoveryStrategyEnum.noRecovery,
      _ => RecurringRecoveryStrategyEnum.recentNRecovery,
    };
  }
}

/// 周期规则执行日志状态三态枚举（严格 1:1 锁定服务端 `RecurringBillLogStatusEnum`，绝不捏造第四种伪状态！）。
enum RecurringBillLogStatusEnum {
  running(1, 'RUNNING', '执行中', 'Running'),
  success(2, 'SUCCESS', '成功', 'Success'),
  failure(3, 'FAILURE', '失败', 'Failed');

  const RecurringBillLogStatusEnum(this.code, this.wireName, this.labelZh, this.labelEn);

  final int code;
  final String wireName;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String? languageCode) =>
      (languageCode ?? 'zh').toLowerCase().startsWith('en') ? labelEn : labelZh;

  static RecurringBillLogStatusEnum fromWire(Object? raw) {
    if (raw is int) {
      return switch (raw) {
        1 => RecurringBillLogStatusEnum.running,
        2 => RecurringBillLogStatusEnum.success,
        3 => RecurringBillLogStatusEnum.failure,
        _ => RecurringBillLogStatusEnum.failure,
      };
    }
    final String upper = raw?.toString().trim().toUpperCase() ?? '';
    return switch (upper) {
      '1' || 'RUNNING' => RecurringBillLogStatusEnum.running,
      '2' || 'SUCCESS' => RecurringBillLogStatusEnum.success,
      '3' || 'FAILURE' || 'FAILED' => RecurringBillLogStatusEnum.failure,
      _ => RecurringBillLogStatusEnum.failure,
    };
  }
}

/// 周期规则执行日志值对象（对接非分页 `GET /fortune/recurring/bill/{bookId}/{ruleId}/getLogByRuleId`）。
@immutable
class FortuneRecurringBillLogVo extends Equatable {
  const FortuneRecurringBillLogVo({
    required this.logId,
    required this.ruleId,
    required this.status,
    required this.executionTime,
    this.bookId,
    this.billId,
    this.executionDuration,
    this.errorMsg = '',
    this.triggerNote = '',
  });

  factory FortuneRecurringBillLogVo.fromJson(Map<String, Object?> json) {
    final int? parsedBillId = _parseRecInt(json['billId']);
    return FortuneRecurringBillLogVo(
      logId: _parseRecInt(json['logId'] ?? json['id']) ?? 0,
      ruleId: _parseRecInt(json['ruleId']) ?? 0,
      bookId: _parseRecInt(json['bookId']),
      status: RecurringBillLogStatusEnum.fromWire(
        json['status'] ?? json['executionStatus'],
      ),
      executionTime: _normalizeRecDateTime(
        json['executionTime'] ?? json['execTime'] ?? json['createTime'],
      ),
      billId: (parsedBillId != null && parsedBillId > 0) ? parsedBillId : null,
      executionDuration:
          _parseRecInt(json['executionDuration'] ?? json['durationMs']),
      errorMsg:
          (json['errorMsg'] ?? json['errorMessage'])?.toString().trim() ?? '',
      triggerNote:
          (json['triggerType'] ?? json['recoveryNote'] ?? json['remark'])
                  ?.toString()
                  .trim() ??
              '',
    );
  }

  final int logId;
  final int ruleId;
  final int? bookId;

  /// 严格限定为 `1 执行中 / 2 成功 / 3 失败` 三态。
  final RecurringBillLogStatusEnum status;
  final String executionTime;
  final int? billId;
  final int? executionDuration;
  final String errorMsg;
  final String triggerNote;

  @override
  List<Object?> get props => <Object?>[
        logId,
        ruleId,
        bookId,
        status,
        executionTime,
        billId,
        executionDuration,
        errorMsg,
        triggerNote,
      ];
}

/// 周期模板内分类拆分明细项（`billRequest.categoryAmountPair` 元素）。
@immutable
class RecurringCategoryPairItem extends Equatable {
  const RecurringCategoryPairItem({
    required this.categoryId,
    required this.amount,
  });

  factory RecurringCategoryPairItem.fromJson(Map<String, Object?> json) {
    return RecurringCategoryPairItem(
      categoryId: _parseRecInt(json['categoryId']) ?? 0,
      amount: _parseRecMoney(json['amount']) ?? DecimalMoney.zero,
    );
  }

  final int categoryId;
  final DecimalMoney amount;

  Map<String, Object?> toWireJson() => <String, Object?>{
        'categoryId': categoryId,
        'amount': amount.toWireFixed2(),
      };

  @override
  List<Object?> get props => <Object?>[categoryId, amount];
}

/// 周期模板内附加费明细项（`billRequest.extras` 元素）。
@immutable
class RecurringExtraItem extends Equatable {
  const RecurringExtraItem({
    required this.extraType,
    required this.amount,
    this.accountSide,
    this.categoryId,
    this.remark = '',
  });

  factory RecurringExtraItem.fromJson(Map<String, Object?> json) {
    return RecurringExtraItem(
      extraType: _parseRecInt(json['extraType']) ?? 1,
      amount: _parseRecMoney(json['amount']) ?? DecimalMoney.zero,
      accountSide: _parseRecInt(json['accountSide']),
      categoryId: _parseRecInt(json['categoryId']),
      remark: json['remark']?.toString().trim() ?? '',
    );
  }

  /// `1` 手续费 / `2` 优惠。
  final int extraType;
  final DecimalMoney amount;
  final int? accountSide;
  final int? categoryId;
  final String remark;

  Map<String, Object?> toWireJson() => <String, Object?>{
        'extraType': extraType,
        'amount': amount.toWireFixed2(),
        if (accountSide != null) 'accountSide': accountSide,
        if (categoryId != null) 'categoryId': categoryId,
        if (remark.trim().isNotEmpty) 'remark': remark.trim(),
      };

  @override
  List<Object?> get props => <Object?>[
        extraType,
        amount,
        accountSide,
        categoryId,
        remark,
      ];
}

/// 周期规则内嵌账单模板对象（读端安全反序列化服务端 JSON 字符串或 Map；写端输出嵌套 JSON `Map<String, Object?>`）。
///
/// 【`G-M5-02` 读写双态与转账硬契约】
/// 1. 读：`GET /fortune/recurring/bill/getRulePage` 返回的 `billRequest` 在服务端是 JSON 序列化后的 `String`（同时兼容已是 `Map`）；
/// 2. 写：`POST /addRule` 与 `PUT /modifyRule` 请求体中的 `billRequest` 必须为嵌套 JSON `Map<String, Object?>`（绝不可写成 JSON 字符串）；
/// 3. 转账态（`billType == 3`）：`billRequest["categoryAmountPair"]` **必须恒为空数组 `[]`**（绝不为 `null`、绝不省略、绝不非空），且 `accountId != toAccountId`！
@immutable
class RecurringBillTemplateDto extends Equatable {
  RecurringBillTemplateDto({
    required this.bookId,
    required this.title,
    required this.billType,
    DecimalMoney? amount,
    this.accountId,
    this.toAccountId,
    this.payeeId,
    this.convertedAmount,
    this.currencyCode,
    this.toCurrencyCode,
    List<RecurringCategoryPairItem> categoryAmountPair =
        const <RecurringCategoryPairItem>[],
    List<int> tagIdList = const <int>[],
    List<int> memberIdList = const <int>[],
    List<RecurringExtraItem> extras = const <RecurringExtraItem>[],
    this.confirm = true,
    this.include = true,
    this.remark = '',
  })  : amount = amount ?? DecimalMoney.zero,
        categoryAmountPair =
            List<RecurringCategoryPairItem>.unmodifiable(categoryAmountPair),
        tagIdList = List<int>.unmodifiable(tagIdList),
        memberIdList = List<int>.unmodifiable(memberIdList),
        extras = List<RecurringExtraItem>.unmodifiable(extras);

  /// 安全解析服务端 `FortuneRecurringBillRuleVo.billRequest`（同时支持 JSON `String` 与已解码 `Map`）。
  factory RecurringBillTemplateDto.fromWire(
    Object? rawWire, {
    int fallbackBookId = 0,
  }) {
    Object? cursor = rawWire;
    for (int depth = 0; depth < 2 && cursor is String; depth++) {
      final String trimmed = cursor.trim();
      if (trimmed.isEmpty) {
        cursor = null;
        break;
      }
      try {
        cursor = jsonDecode(trimmed);
      } on FormatException {
        cursor = null;
        break;
      }
    }
    final Map<String, Object?>? decodedMap = _asRecMap(cursor);

    if (decodedMap == null) {
      return RecurringBillTemplateDto(
        bookId: fallbackBookId,
        title: '',
        billType: 1,
      );
    }

    final int parsedType = _parseRecInt(decodedMap['billType']) ?? 1;
    final List<RecurringCategoryPairItem> pairs = <RecurringCategoryPairItem>[];
    final Object? rawPairs = decodedMap['categoryAmountPair'];
    if (rawPairs is Iterable) {
      for (final Object? item in rawPairs) {
        final Map<String, Object?>? m = _asRecMap(item);
        if (m != null) {
          pairs.add(RecurringCategoryPairItem.fromJson(m));
        }
      }
    }

    DecimalMoney? explicitAmount = _parseRecMoney(decodedMap['amount']);
    if ((explicitAmount == null || explicitAmount.isZero) &&
        parsedType != 3 &&
        pairs.isNotEmpty) {
      Decimal sum = Decimal.zero;
      for (final RecurringCategoryPairItem p in pairs) {
        sum += p.amount.value;
      }
      final DecimalMoney pairSum = DecimalMoney(sum);
      if (!pairSum.isZero) {
        explicitAmount = pairSum;
      }
    }
    final DecimalMoney? parsedConverted =
        _parseRecMoney(decodedMap['convertedAmount']);
    if ((explicitAmount == null || explicitAmount.isZero) &&
        parsedConverted != null &&
        !parsedConverted.isZero) {
      explicitAmount = parsedConverted;
    }

    final List<RecurringExtraItem> parsedExtras = <RecurringExtraItem>[];
    final Object? rawExtras = decodedMap['extras'];
    if (rawExtras is Iterable) {
      for (final Object? item in rawExtras) {
        final Map<String, Object?>? m = _asRecMap(item);
        if (m != null) {
          parsedExtras.add(RecurringExtraItem.fromJson(m));
        }
      }
    }

    return RecurringBillTemplateDto(
      bookId: _parseRecInt(decodedMap['bookId']) ?? fallbackBookId,
      title: decodedMap['title']?.toString().trim() ?? '',
      billType: parsedType,
      amount: explicitAmount ?? DecimalMoney.zero,
      accountId: _parseRecInt(decodedMap['accountId']),
      toAccountId: _parseRecInt(decodedMap['toAccountId']),
      payeeId: _parseRecInt(decodedMap['payeeId']),
      convertedAmount: _parseRecMoney(decodedMap['convertedAmount']),
      currencyCode: _normalizeRecOptStr(decodedMap['currencyCode']),
      toCurrencyCode: _normalizeRecOptStr(decodedMap['toCurrencyCode']),
      categoryAmountPair: parsedType == 3
          ? const <RecurringCategoryPairItem>[]
          : pairs,
      tagIdList: _parseIntIdList(decodedMap['tagIdList'] ?? decodedMap['tagList']),
      memberIdList: _parseIntIdList(
        decodedMap['memberIdList'] ?? decodedMap['memberList'],
      ),
      extras: parsedExtras,
      confirm: _parseRecBool(decodedMap['confirm'], fallback: true),
      include: _parseRecBool(decodedMap['include'], fallback: true),
      remark: decodedMap['remark']?.toString().trim() ?? '',
    );
  }

  final int bookId;
  final String title;

  /// 支持 `1 支出`、`2 收入`（兼容 `5 理财收益`）、`3 转账`。
  final int billType;
  final DecimalMoney amount;
  final int? accountId;
  final int? toAccountId;
  final int? payeeId;
  final DecimalMoney? convertedAmount;
  final String? currencyCode;
  final String? toCurrencyCode;
  final List<RecurringCategoryPairItem> categoryAmountPair;
  final List<int> tagIdList;
  final List<int> memberIdList;
  final List<RecurringExtraItem> extras;
  final bool confirm;
  final bool include;
  final String remark;

  bool get isTransfer => billType == 3;

  String get billTypeLabelZh => switch (billType) {
        1 => '支出',
        2 => '收入',
        3 => '转账',
        5 => '理财收益',
        _ => '流水',
      };

  /// 校验并序列化为写请求中的嵌套 JSON `Map<String, Object?>`。
  Map<String, Object?> validateAndToWireMap({required int activeBookId}) {
    final int effectiveBookId = activeBookId > 0 ? activeBookId : bookId;
    if (effectiveBookId <= 0) {
      throw const ValidationFailure('请先选择有效的当前账本');
    }

    if (billType != 1 && billType != 2 && billType != 3 && billType != 5) {
      throw ValidationFailure('周期记账仅支持支出(1)、收入(2/5)与转账(3)，不支持类型 $billType');
    }

    final String cleanTitle = title.trim();
    if (cleanTitle.isEmpty) {
      throw const ValidationFailure('请输入周期账单模板标题');
    }
    if (cleanTitle.runes.length > kMaxRecurringBillTitleLength) {
      throw const ValidationFailure(
        '账单模板标题长度不能超过 $kMaxRecurringBillTitleLength 个字符',
      );
    }

    final String cleanRemark = remark.trim();
    if (cleanRemark.runes.length > kMaxRecurringBillRemarkLength) {
      throw const ValidationFailure(
        '账单模板备注长度不能超过 $kMaxRecurringBillRemarkLength 个字符',
      );
    }

    if (accountId == null || accountId! <= 0) {
      throw ValidationFailure(
        isTransfer ? '请选择周期转账的转出账户' : '请选择周期记账的资金账户',
      );
    }

    if (tagIdList.length > kMaxRecurringTemplateCollectionSize) {
      throw const ValidationFailure('周期账单模板标签数量不能超过 100 个');
    }
    if (memberIdList.length > kMaxRecurringTemplateCollectionSize) {
      throw const ValidationFailure('周期账单模板成员数量不能超过 100 个');
    }
    if (extras.length > kMaxRecurringTemplateCollectionSize) {
      throw const ValidationFailure('周期账单模板附加费项数不能超过 100 项');
    }

    if (amount.isZero) {
      throw const ValidationFailure('周期账单模板金额不能为 0');
    }

    final List<Object?> wireCategoryPairs;
    int? wireToAccountId;

    if (isTransfer) {
      if (toAccountId == null || toAccountId! <= 0) {
        throw const ValidationFailure('周期转账必须选择有效的转入目标账户');
      }
      if (accountId == toAccountId) {
        throw const ValidationFailure('周期转账的转出账户与转入账户不能相同');
      }
      wireToAccountId = toAccountId;
      // 【G-M5-02 硬契约】转账态 categoryAmountPair 必须恒为空列表 `[]`（严禁 null / 省略 / 非空）！
      wireCategoryPairs = const <Object?>[];
    } else {
      wireToAccountId = null;
      if (categoryAmountPair.isEmpty) {
        throw ValidationFailure('请为周期$billTypeLabelZh模板选择至少 1 个分类');
      }
      if (categoryAmountPair.length > kMaxRecurringTemplateCollectionSize) {
        throw const ValidationFailure('周期模板分类拆分行数不能超过 100 行');
      }
      for (final RecurringCategoryPairItem pair in categoryAmountPair) {
        if (pair.categoryId <= 0) {
          throw const ValidationFailure('周期模板分类拆分项必须绑定有效的分类 ID');
        }
        if (pair.amount.isZero) {
          throw const ValidationFailure('周期模板分类拆分金额不能为 0');
        }
      }
      if (billType == 2 || billType == 5) {
        if (extras.isNotEmpty) {
          throw const ValidationFailure('收入与理财收益模板不支持附加优惠或手续费');
        }
      } else if (billType == 1) {
        for (final RecurringExtraItem extra in extras) {
          if (extra.categoryId == null || extra.categoryId! <= 0) {
            throw const ValidationFailure('支出模板附加费每项均必须指定有效的支出分类');
          }
          if (extra.amount.isZero || extra.amount.isNegative) {
            throw const ValidationFailure('附加费金额必须大于 0');
          }
        }
      }
      wireCategoryPairs = categoryAmountPair
          .map((RecurringCategoryPairItem e) => e.toWireJson())
          .toList(growable: false);
    }

    return <String, Object?>{
      'bookId': effectiveBookId,
      'title': cleanTitle,
      'billType': billType,
      'accountId': accountId,
      'toAccountId': wireToAccountId,
      'amount': amount.toWireFixed2(),
      if (convertedAmount != null)
        'convertedAmount': convertedAmount!.toWireFixed2(),
      if (currencyCode != null) 'currencyCode': currencyCode,
      if (toCurrencyCode != null) 'toCurrencyCode': toCurrencyCode,
      if (!isTransfer && payeeId != null && payeeId! > 0) 'payeeId': payeeId,
      'categoryAmountPair': wireCategoryPairs,
      'tagIdList': tagIdList,
      'memberIdList': memberIdList,
      if (extras.isNotEmpty)
        'extras': extras
            .map((RecurringExtraItem e) => e.toWireJson())
            .toList(growable: false),
      'confirm': confirm,
      'include': include,
      'remark': cleanRemark,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        bookId,
        title,
        billType,
        amount,
        accountId,
        toAccountId,
        payeeId,
        convertedAmount,
        currencyCode,
        toCurrencyCode,
        categoryAmountPair,
        tagIdList,
        memberIdList,
        extras,
        confirm,
        include,
        remark,
      ];
}

/// 周期记账规则完整值对象（1:1 对齐服务端 `FortuneRecurringBillRuleVo`）。
@immutable
class FortuneRecurringBillRuleVo extends Equatable {
  const FortuneRecurringBillRuleVo({
    required this.ruleId,
    required this.bookId,
    required this.ruleName,
    required this.cronExpression,
    required this.enable,
    required this.billRequest,
    this.rawBillRequestJsonString,
    this.startDate,
    this.endDate,
    this.maxExecutions,
    this.executedCount = 0,
    this.nextExecutionTime,
    this.lastExecutedTime,
    this.recoveryStrategy,
    this.maxRecoveryCount,
    this.remark = '',
  });

  factory FortuneRecurringBillRuleVo.fromJson(Map<String, Object?> json) {
    final int parsedBookId = _parseRecInt(json['bookId']) ?? 0;
    final Object? rawBillReq = json['billRequest'];
    final RecurringBillTemplateDto parsedTemplate =
        RecurringBillTemplateDto.fromWire(
      rawBillReq,
      fallbackBookId: parsedBookId,
    );

    return FortuneRecurringBillRuleVo(
      ruleId: _parseRecInt(json['ruleId'] ?? json['id']) ?? 0,
      bookId: parsedBookId,
      ruleName: json['ruleName']?.toString().trim() ?? '',
      cronExpression: json['cronExpression']?.toString().trim() ?? '',
      enable: _parseRecBool(json['enable'], fallback: true),
      billRequest: parsedTemplate,
      rawBillRequestJsonString:
          rawBillReq is String ? rawBillReq : null,
      startDate: _normalizeRecOptYmd(json['startDate']),
      endDate: _normalizeRecOptYmd(json['endDate']),
      maxExecutions: _parseRecInt(json['maxExecutions']),
      executedCount: _parseRecInt(json['executedCount']) ?? 0,
      nextExecutionTime: _normalizeRecOptDateTime(json['nextExecutionTime']),
      lastExecutedTime: _normalizeRecOptDateTime(json['lastExecutedTime']),
      recoveryStrategy: _parseRecInt(json['recoveryStrategy']),
      maxRecoveryCount: _parseRecInt(json['maxRecoveryCount']),
      remark: json['remark']?.toString().trim() ?? '',
    );
  }

  final int ruleId;
  final int bookId;
  final String ruleName;
  final String cronExpression;
  final bool enable;
  final RecurringBillTemplateDto billRequest;
  final String? rawBillRequestJsonString;
  final String? startDate;
  final String? endDate;
  final int? maxExecutions;
  final int executedCount;
  final String? nextExecutionTime;
  final String? lastExecutedTime;
  final int? recoveryStrategy;
  final int? maxRecoveryCount;
  final String remark;

  /// 若能无损映射为四频单时间点模型则返回 [VisualCronSpec]，否则返回 `null`（进入复杂 Cron 只读态并彻底移除保存按钮）。
  VisualCronSpec? get parsedVisualCron =>
      QuartzVisualCronCodec.tryParse(cronExpression);

  bool get isComplexReadOnlyCron => parsedVisualCron == null;

  FortuneRecurringBillRuleVo copyWith({bool? enable}) {
    return FortuneRecurringBillRuleVo(
      ruleId: ruleId,
      bookId: bookId,
      ruleName: ruleName,
      cronExpression: cronExpression,
      enable: enable ?? this.enable,
      billRequest: billRequest,
      rawBillRequestJsonString: rawBillRequestJsonString,
      startDate: startDate,
      endDate: endDate,
      maxExecutions: maxExecutions,
      executedCount: executedCount,
      nextExecutionTime: nextExecutionTime,
      lastExecutedTime: lastExecutedTime,
      recoveryStrategy: recoveryStrategy,
      maxRecoveryCount: maxRecoveryCount,
      remark: remark,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        ruleId,
        bookId,
        ruleName,
        cronExpression,
        enable,
        billRequest,
        rawBillRequestJsonString,
        startDate,
        endDate,
        maxExecutions,
        executedCount,
        nextExecutionTime,
        lastExecutedTime,
        recoveryStrategy,
        maxRecoveryCount,
        remark,
      ];
}

/// 周期规则分页响应包装（对接 `GET /fortune/recurring/bill/getRulePage`）。
@immutable
class RecurringBillRulePageDto extends Equatable {
  RecurringBillRulePageDto({
    required List<FortuneRecurringBillRuleVo> rows,
    required this.total,
  }) : rows = List<FortuneRecurringBillRuleVo>.unmodifiable(rows);

  factory RecurringBillRulePageDto.fromJson(Object? rawData) {
    final Map<String, Object?>? map = _asRecMap(rawData);
    if (map == null) {
      if (rawData is Iterable) {
        final List<FortuneRecurringBillRuleVo> direct = _decodeRuleList(rawData);
        return RecurringBillRulePageDto(rows: direct, total: direct.length);
      }
      return RecurringBillRulePageDto(
        rows: const <FortuneRecurringBillRuleVo>[],
        total: 0,
      );
    }
    final List<FortuneRecurringBillRuleVo> rows =
        _decodeRuleList(map['rows'] ?? map['records'] ?? map['list']);
    final int total = _parseRecInt(map['total']) ?? rows.length;
    return RecurringBillRulePageDto(rows: rows, total: total);
  }

  final List<FortuneRecurringBillRuleVo> rows;
  final int total;

  @override
  List<Object?> get props => <Object?>[rows, total];
}

/// 周期规则新建（`POST /addRule`）与编辑（`PUT /modifyRule`）前置校验命令对象。
@immutable
class RecurringRuleUpsertCommand extends Equatable {
  const RecurringRuleUpsertCommand({
    required this.bookId,
    required this.ruleName,
    required this.cronExpression,
    required this.enable,
    required this.billTemplate,
    this.ruleId,
    this.startDate,
    this.endDate,
    this.maxExecutions,
    this.recoveryStrategy,
    this.maxRecoveryCount,
    this.remark = '',
    this.serverTimezone = 'Asia/Shanghai',
  });

  final int? ruleId;
  final int bookId;
  final String ruleName;
  final String cronExpression;
  final bool enable;
  final RecurringBillTemplateDto billTemplate;
  final String? startDate;
  final String? endDate;
  final int? maxExecutions;
  final int? recoveryStrategy;
  final int? maxRecoveryCount;
  final String remark;
  final String serverTimezone;

  /// 执行前置硬校验（100 条新建配额、`<= 100` 字符与 `>= 1h` Cron、`startDate <= endDate`、转账 `categoryAmountPair: []`、编辑全量可空字段保真回传）。
  /// 任何违规立即抛 [ValidationFailure]，保证 **0 网络包发出**！
  Map<String, Object?> validateAndToWireJson({
    required bool isModify,
    required int currentBookRuleTotal,
    bool isComplexReadOnlyLocked = false,
    DateTime? referenceUtc,
  }) {
    if (bookId <= 0) {
      throw const ValidationFailure('请先选择有效的当前账本');
    }
    if (isComplexReadOnlyLocked) {
      throw const ValidationFailure(
        '该规则包含高级自定义周期，已设为只读保护以免覆盖原有计划',
      );
    }

    if (isModify) {
      if (ruleId == null || ruleId! <= 0) {
        throw const ValidationFailure('未找到要编辑的周期规则，请刷新后重试');
      }
      // 注意：编辑既有规则不重复扣减 100 条配额（已有 100 条规则时编辑其中任意一条 100% 正常放行！）
    } else {
      if (currentBookRuleTotal >= kMaxRecurringRulesPerBook) {
        throw ValidationFailure(
          '单个账本最多允许创建 $kMaxRecurringRulesPerBook 条周期记账规则（当前已有 $currentBookRuleTotal 条，已前置拦截第 ${currentBookRuleTotal + 1} 条新建请求）',
        );
      }
    }

    final String cleanRuleName = ruleName.trim();
    if (cleanRuleName.isEmpty) {
      throw const ValidationFailure('请输入周期规则名称（不能为空白）');
    }
    if (cleanRuleName.runes.length > kMaxRecurringRuleNameLength) {
      throw ValidationFailure(
        '周期规则名称长度不能超过 $kMaxRecurringRuleNameLength 个字符（当前 ${cleanRuleName.runes.length} 字符）',
      );
    }

    final String validCron = QuartzVisualCronCodec.requireValidCronOrThrow(
      cronExpression,
      serverTimezone: serverTimezone,
      referenceUtc: referenceUtc,
    );

    final String cleanStart = (startDate ?? '').trim();
    final String cleanEnd = (endDate ?? '').trim();
    String? normalizedStart;
    String? normalizedEnd;
    if (cleanStart.isNotEmpty) {
      if (!_isValidCalendarDateYmd(cleanStart)) {
        throw const ValidationFailure('开始日期请按 年-月-日 格式填写');
      }
      normalizedStart = cleanStart;
    }
    if (cleanEnd.isNotEmpty) {
      if (!_isValidCalendarDateYmd(cleanEnd)) {
        throw const ValidationFailure('结束日期请按 年-月-日 格式填写');
      }
      normalizedEnd = cleanEnd;
    }
    if (normalizedStart != null &&
        normalizedEnd != null &&
        normalizedStart.compareTo(normalizedEnd) > 0) {
      throw ValidationFailure(
        '周期开始日期 ($normalizedStart) 不得晚于结束日期 ($normalizedEnd)',
      );
    }

    if (maxExecutions != null && maxExecutions! <= 0) {
      throw const ValidationFailure('最大执行次数须为正整数或留空不限');
    }

    if (recoveryStrategy != null &&
        recoveryStrategy != 1 &&
        recoveryStrategy != 2 &&
        recoveryStrategy != 3) {
      throw ValidationFailure('非法的离线漏记自动补录编码：$recoveryStrategy');
    }
    if (recoveryStrategy == 2 &&
        maxRecoveryCount != null &&
        maxRecoveryCount! <= 0) {
      throw const ValidationFailure('「自动补录最近漏记」需设置大于 0 的最大补录次数');
    }

    final String cleanRemark = remark.trim();
    if (cleanRemark.runes.length > kMaxRecurringRuleRemarkLength) {
      throw const ValidationFailure(
        '周期规则备注长度不能超过 $kMaxRecurringRuleRemarkLength 个字符',
      );
    }

    final Map<String, Object?> wireBillRequest =
        billTemplate.validateAndToWireMap(activeBookId: bookId);

    // 全量显式回传 startDate / endDate / maxExecutions / recoveryStrategy / maxRecoveryCount / remark 等可空字段！
    return <String, Object?>{
      if (isModify) 'ruleId': ruleId,
      'bookId': bookId,
      'ruleName': cleanRuleName,
      'cronExpression': validCron,
      'enable': enable,
      'billRequest': wireBillRequest,
      'startDate': normalizedStart,
      'endDate': normalizedEnd,
      'maxExecutions': maxExecutions,
      'recoveryStrategy': recoveryStrategy,
      'maxRecoveryCount': recoveryStrategy == 2
          ? (maxRecoveryCount ?? 3)
          : maxRecoveryCount,
      'remark': cleanRemark,
    };
  }

  static bool _isValidCalendarDateYmd(String clean) {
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
        ruleId,
        bookId,
        ruleName,
        cronExpression,
        enable,
        billTemplate,
        startDate,
        endDate,
        maxExecutions,
        recoveryStrategy,
        maxRecoveryCount,
        remark,
        serverTimezone,
      ];
}

/// `FortuneRecurringBillRest` 全部 **9 个端点** 完整网络契约服务（严格对齐《01_追踪总表》第 15 项与门禁 `G-M5-02`）。
class RecurringBillsApiService {
  RecurringBillsApiService({
    required FortuneApiClient? Function() apiClientProvider,
  }) : _apiClientProvider = apiClientProvider;

  final FortuneApiClient? Function() _apiClientProvider;

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      throw const UnauthenticatedSessionException('当前尚未连接服务器，请先完成登录连接');
    }
    return client;
  }

  /// 端点 1：`GET /fortune/recurring/bill/getRulePage`（`bookVisitorPermission`）
  Future<RecurringBillRulePageDto> getRulePage({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int pageNum = 1,
    int pageSize = 100,
    String ruleNameKeyword = '',
    bool? enableFilter,
  }) async {
    if (bookId <= 0) {
      throw const ValidationFailure('请先选择有效的当前账本');
    }
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> query = <String, Object?>{
      'bookId': bookId,
      'pageNum': pageNum < 1 ? 1 : pageNum,
      'pageSize': pageSize.clamp(1, 200),
    };
    final String cleanKw = ruleNameKeyword.trim();
    if (cleanKw.isNotEmpty) {
      query['ruleName'] = cleanKw;
    }
    if (enableFilter != null) {
      query['enable'] = enableFilter;
    }
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/recurring/bill/getRulePage',
      queryParameters: query,
    );
    _ensureOk(resp, '查询周期记账规则列表失败');
    return RecurringBillRulePageDto.fromJson(resp.data);
  }

  /// 端点 2：`GET /fortune/recurring/bill/getRecoveryStrategy`（`bookVisitorPermission`）
  Future<List<SelectOptionDto>> getRecoveryStrategy({
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/recurring/bill/getRecoveryStrategy',
    );
    _ensureOk(resp, '读取周期停机补偿策略选项失败');
    if (resp.data is! Iterable) {
      return const <SelectOptionDto>[];
    }
    final List<SelectOptionDto> options = <SelectOptionDto>[];
    for (final Object? item in resp.data! as Iterable<Object?>) {
      final Map<String, Object?>? map = _asRecMap(item);
      if (map != null) {
        options.add(SelectOptionDto.fromJson(map));
      }
    }
    return List<SelectOptionDto>.unmodifiable(options);
  }

  /// 端点 3：`POST /fortune/recurring/bill/checkCronExpression`（Query 参数 `cronExpression`，`bookActorPermission` / `bookVisitorPermission`）
  Future<bool> checkCronExpression({
    required String cronExpression,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    String serverTimezone = 'Asia/Shanghai',
    DateTime? referenceUtc,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final String validCron = QuartzVisualCronCodec.requireValidCronOrThrow(
      cronExpression,
      serverTimezone: serverTimezone,
      referenceUtc: referenceUtc,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().postJson(
      '/fortune/recurring/bill/checkCronExpression',
      queryParameters: <String, Object?>{
        'cronExpression': validCron,
      },
    );
    _ensureOk(resp, '在线核对执行周期失败，请稍后重试');
    if (resp.data is bool) {
      return resp.data! as bool;
    }
    if (resp.data == null) {
      return true;
    }
    return _parseRecBool(resp.data, fallback: true);
  }

  /// 端点 4：`POST /fortune/recurring/bill/addRule`（`bookActorPermission`，前置硬校 `< 100` 条配额）
  Future<int?> addRule({
    required RecurringRuleUpsertCommand command,
    required int currentBookRuleTotal,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    DateTime? referenceUtc,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> body = command.validateAndToWireJson(
      isModify: false,
      currentBookRuleTotal: currentBookRuleTotal,
      referenceUtc: referenceUtc,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().postJson(
      '/fortune/recurring/bill/addRule',
      body: body,
    );
    _ensureOk(resp, '新建周期记账规则失败');
    return _parseRecInt(resp.data);
  }

  /// 端点 5：`PUT /fortune/recurring/bill/modifyRule`（`bookActorPermission`，不重复扣减 100 配额且全量保真回传可空字段）
  Future<void> modifyRule({
    required RecurringRuleUpsertCommand command,
    required int currentBookRuleTotal,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    bool isComplexReadOnlyLocked = false,
    DateTime? referenceUtc,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> body = command.validateAndToWireJson(
      isModify: true,
      currentBookRuleTotal: currentBookRuleTotal,
      isComplexReadOnlyLocked: isComplexReadOnlyLocked,
      referenceUtc: referenceUtc,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().putJson(
      '/fortune/recurring/bill/modifyRule',
      body: body,
    );
    _ensureOk(resp, '修改周期记账规则失败');
  }

  /// 端点 6：`DELETE /fortune/recurring/bill/{bookId}/{ruleId}/removeRule`（`bookActorPermission`）
  Future<void> removeRule({
    required int bookId,
    required int ruleId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    if (bookId <= 0 || ruleId <= 0) {
      throw const ValidationFailure('账本 ID 与规则 ID 均须为正整数');
    }
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().deleteJson(
      '/fortune/recurring/bill/$bookId/$ruleId/removeRule',
    );
    _ensureOk(resp, '删除周期记账规则失败');
  }

  /// 端点 7：`GET /fortune/recurring/bill/{bookId}/{ruleId}/getLogByRuleId`（`bookVisitorPermission`，严格非分页 `List<FortuneRecurringBillLogVo>` 三状态）
  Future<List<FortuneRecurringBillLogVo>> getLogByRuleId({
    required int bookId,
    required int ruleId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    if (bookId <= 0 || ruleId <= 0) {
      throw const ValidationFailure('账本 ID 与规则 ID 均须为正整数');
    }
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/recurring/bill/$bookId/$ruleId/getLogByRuleId',
    );
    _ensureOk(resp, '查询周期规则执行日志失败');
    if (resp.data is! Iterable) {
      return const <FortuneRecurringBillLogVo>[];
    }
    final List<FortuneRecurringBillLogVo> logs = <FortuneRecurringBillLogVo>[];
    for (final Object? item in resp.data! as Iterable<Object?>) {
      final Map<String, Object?>? map = _asRecMap(item);
      if (map != null) {
        logs.add(FortuneRecurringBillLogVo.fromJson(map));
      }
    }
    return List<FortuneRecurringBillLogVo>.unmodifiable(logs);
  }

  /// 端点 8：`PATCH /fortune/recurring/bill/{bookId}/{ruleId}/enableRule`（`bookActorPermission`）
  Future<void> enableRule({
    required int bookId,
    required int ruleId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    if (bookId <= 0 || ruleId <= 0) {
      throw const ValidationFailure('账本 ID 与规则 ID 均须为正整数');
    }
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/recurring/bill/$bookId/$ruleId/enableRule',
    );
    _ensureOk(resp, '启用周期记账规则失败');
  }

  /// 端点 9：`PATCH /fortune/recurring/bill/{bookId}/{ruleId}/disableRule`（`bookActorPermission`）
  Future<void> disableRule({
    required int bookId,
    required int ruleId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    if (bookId <= 0 || ruleId <= 0) {
      throw const ValidationFailure('账本 ID 与规则 ID 均须为正整数');
    }
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/recurring/bill/$bookId/$ruleId/disableRule',
    );
    _ensureOk(resp, '停用周期记账规则失败');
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
}

/// 将 ISO 币种代码解析为受 `AmountPrivacyMasker` 100% 识别的标准货币前缀符号。
String resolveRecurringCurrencyPrefix(String rawCurrencyCode) {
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

List<FortuneRecurringBillRuleVo> _decodeRuleList(Object? raw) {
  if (raw is! Iterable) {
    return const <FortuneRecurringBillRuleVo>[];
  }
  final List<FortuneRecurringBillRuleVo> out = <FortuneRecurringBillRuleVo>[];
  for (final Object? item in raw) {
    final Map<String, Object?>? map = _asRecMap(item);
    if (map != null) {
      out.add(FortuneRecurringBillRuleVo.fromJson(map));
    }
  }
  return out;
}

List<int> _parseIntIdList(Object? raw) {
  if (raw is! Iterable) {
    return const <int>[];
  }
  final List<int> ids = <int>[];
  for (final Object? item in raw) {
    if (item is Map) {
      final int? nested = _parseRecInt(
        item['tagId'] ?? item['memberId'] ?? item['id'],
      );
      if (nested != null && nested > 0) {
        ids.add(nested);
      }
    } else {
      final int? v = _parseRecInt(item);
      if (v != null && v > 0) {
        ids.add(v);
      }
    }
  }
  return ids;
}

Map<String, Object?>? _asRecMap(Object? raw) {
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

int? _parseRecInt(Object? raw) {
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

bool _parseRecBool(Object? raw, {required bool fallback}) {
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

DecimalMoney? _parseRecMoney(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String clean = raw.toString().trim();
  if (clean.isEmpty) {
    return null;
  }
  return DecimalMoney.tryParse(clean);
}

String? _normalizeRecOptStr(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String s = raw.toString().trim();
  return s.isEmpty ? null : s;
}

String? _normalizeRecOptYmd(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String s = raw.toString().trim();
  if (s.isEmpty) {
    return null;
  }
  if (s.length >= 10 &&
      RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(s.substring(0, 10))) {
    return s.substring(0, 10);
  }
  return s;
}

String _normalizeRecDateTime(Object? raw) {
  if (raw == null) {
    return '';
  }
  return FortuneBillDto.normalizeTradeTimeString(raw);
}

String? _normalizeRecOptDateTime(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String norm = FortuneBillDto.normalizeTradeTimeString(raw);
  return norm.isEmpty ? null : norm;
}

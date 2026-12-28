import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/quick_add/data/quick_add_models_and_service.dart';
import 'package:meta/meta.dart';

/// 极速记账台双槽草稿表单反序列化快照（100% 覆盖全部表单字段与历史 4 位小数脏位，**0 字节原始附件数据**）。
@immutable
class QuickAddDraftFormSnapshot extends Equatable {
  QuickAddDraftFormSnapshot({
    required this.isEditSlot,
    required this.billType,
    this.editingBillId,
    this.mainExpression = '',
    this.untouchedMainHistoricalAmount,
    this.isMainAmountTouched = true,
    this.isMultiSplitMode = false,
    List<QuickAddSplitRowDraft> splitRows = const <QuickAddSplitRowDraft>[],
    this.selectedPrimaryCategoryId,
    this.selectedPrimaryCategoryName = '',
    this.selectedAccountId,
    this.fallbackAccountName = '',
    this.fallbackAccountCurrency = '',
    this.selectedToAccountId,
    this.fallbackToAccountName = '',
    this.fallbackToAccountCurrency = '',
    this.transferConvertedAmountExpression = '',
    this.untouchedTransferConvertedAmount,
    this.isTransferConvertedAmountTouched = true,
    this.originalEditAccountId,
    this.originalEditToAccountId,
    this.selectedPayeeId,
    List<int> selectedTagIds = const <int>[],
    List<int> selectedMemberIds = const <int>[],
    this.discountEnabled = false,
    this.discountExpression = '',
    this.untouchedDiscountHistoricalAmount,
    this.isDiscountAmountTouched = true,
    this.discountCategoryId,
    this.discountRemark = '',
    this.feeEnabled = false,
    this.feeExpression = '',
    this.untouchedFeeHistoricalAmount,
    this.isFeeAmountTouched = true,
    this.feeCategoryId,
    this.feeRemark = '',
    this.transferExtraAccountSide = 1,
    List<QuickAddExtraItemDraft>? extraExplicitItemsOverride,
    this.customTitle = '',
    this.hasExplicitCustomTitle = false,
    this.remark = '',
    this.tradeTime = '',
    this.confirm = true,
    this.include = true,
    this.orderId,
    this.orderType,
    this.orderTitle = '',
    this.orderCurrencyCode = 'CNY',
    this.orderExpectedVersion,
    this.orderActionCode,
    this.omittedAttachmentCount = 0,
  })  : splitRows = List<QuickAddSplitRowDraft>.unmodifiable(splitRows),
        selectedTagIds = List<int>.unmodifiable(selectedTagIds),
        selectedMemberIds = List<int>.unmodifiable(selectedMemberIds),
        extraExplicitItemsOverride = extraExplicitItemsOverride == null
            ? null
            : List<QuickAddExtraItemDraft>.unmodifiable(
                extraExplicitItemsOverride,
              );

  factory QuickAddDraftFormSnapshot.fromJson(Map<String, Object?> json) {
    final List<QuickAddSplitRowDraft> splits = <QuickAddSplitRowDraft>[];
    final Object? rawSplits = json['splitRows'];
    if (rawSplits is Iterable) {
      for (final Object? item in rawSplits) {
        final Map<String, Object?>? m = _asDraftMap(item);
        if (m == null) {
          continue;
        }
        splits.add(
          QuickAddSplitRowDraft(
            rowId: m['rowId']?.toString() ?? 's_0',
            categoryId: _parseOptInt(m['categoryId']),
            categoryName: m['categoryName']?.toString() ?? '',
            rawExpression: m['rawExpression']?.toString() ?? '',
            originalHistoricalAmount: _parseOptMoney(
              m['originalHistoricalAmount'],
            ),
            isAmountTouched: _parseBool(m['isAmountTouched'], fallback: true),
          ),
        );
      }
    }

    List<QuickAddExtraItemDraft>? explicitExtras;
    final Object? rawExplicitExtras = json['extraExplicitItemsOverride'];
    if (rawExplicitExtras is Iterable) {
      final List<QuickAddExtraItemDraft> list = <QuickAddExtraItemDraft>[];
      for (final Object? item in rawExplicitExtras) {
        final Map<String, Object?>? m = _asDraftMap(item);
        if (m == null) {
          continue;
        }
        list.add(
          QuickAddExtraItemDraft(
            extraId: _parseOptInt(m['extraId']),
            extraType: _parseOptInt(m['extraType']) ?? 1,
            rawExpression: m['rawExpression']?.toString() ?? '',
            accountSide: _parseOptInt(m['accountSide']) ?? 1,
            categoryId: _parseOptInt(m['categoryId']),
            remark: m['remark']?.toString() ?? '',
            originalHistoricalAmount: _parseOptMoney(
              m['originalHistoricalAmount'],
            ),
            isAmountTouched: _parseBool(m['isAmountTouched'], fallback: true),
          ),
        );
      }
      explicitExtras = list;
    }

    return QuickAddDraftFormSnapshot(
      isEditSlot: _parseBool(json['isEditSlot'], fallback: false),
      billType: _parseOptInt(json['billType']) ?? 1,
      editingBillId: _parseOptInt(json['editingBillId']),
      mainExpression: json['mainExpression']?.toString() ?? '',
      untouchedMainHistoricalAmount: _parseOptMoney(
        json['untouchedMainHistoricalAmount'],
      ),
      isMainAmountTouched:
          _parseBool(json['isMainAmountTouched'], fallback: true),
      isMultiSplitMode: _parseBool(json['isMultiSplitMode'], fallback: false),
      splitRows: splits,
      selectedPrimaryCategoryId: _parseOptInt(
        json['selectedPrimaryCategoryId'],
      ),
      selectedPrimaryCategoryName:
          json['selectedPrimaryCategoryName']?.toString() ?? '',
      selectedAccountId: _parseOptInt(json['selectedAccountId']),
      fallbackAccountName: json['fallbackAccountName']?.toString() ?? '',
      fallbackAccountCurrency:
          json['fallbackAccountCurrency']?.toString() ?? '',
      selectedToAccountId: _parseOptInt(json['selectedToAccountId']),
      fallbackToAccountName: json['fallbackToAccountName']?.toString() ?? '',
      fallbackToAccountCurrency:
          json['fallbackToAccountCurrency']?.toString() ?? '',
      transferConvertedAmountExpression:
          json['transferConvertedAmountExpression']?.toString() ?? '',
      untouchedTransferConvertedAmount: _parseOptMoney(
        json['untouchedTransferConvertedAmount'],
      ),
      isTransferConvertedAmountTouched: _parseBool(
        json['isTransferConvertedAmountTouched'],
        fallback: true,
      ),
      originalEditAccountId: _parseOptInt(json['originalEditAccountId']),
      originalEditToAccountId: _parseOptInt(json['originalEditToAccountId']),
      selectedPayeeId: _parseOptInt(json['selectedPayeeId']),
      selectedTagIds: _parseIntList(json['selectedTagIds']),
      selectedMemberIds: _parseIntList(json['selectedMemberIds']),
      discountEnabled: _parseBool(json['discountEnabled'], fallback: false),
      discountExpression: json['discountExpression']?.toString() ?? '',
      untouchedDiscountHistoricalAmount: _parseOptMoney(
        json['untouchedDiscountHistoricalAmount'],
      ),
      isDiscountAmountTouched:
          _parseBool(json['isDiscountAmountTouched'], fallback: true),
      discountCategoryId: _parseOptInt(json['discountCategoryId']),
      discountRemark: json['discountRemark']?.toString() ?? '',
      feeEnabled: _parseBool(json['feeEnabled'], fallback: false),
      feeExpression: json['feeExpression']?.toString() ?? '',
      untouchedFeeHistoricalAmount: _parseOptMoney(
        json['untouchedFeeHistoricalAmount'],
      ),
      isFeeAmountTouched: _parseBool(json['isFeeAmountTouched'], fallback: true),
      feeCategoryId: _parseOptInt(json['feeCategoryId']),
      feeRemark: json['feeRemark']?.toString() ?? '',
      transferExtraAccountSide:
          _parseOptInt(json['transferExtraAccountSide']) ?? 1,
      extraExplicitItemsOverride: explicitExtras,
      customTitle: json['customTitle']?.toString() ?? '',
      hasExplicitCustomTitle: _parseBool(
        json['hasExplicitCustomTitle'],
        fallback: false,
      ),
      remark: json['remark']?.toString() ?? '',
      tradeTime: json['tradeTime']?.toString() ?? '',
      confirm: _parseBool(json['confirm'], fallback: true),
      include: _parseBool(json['include'], fallback: true),
      orderId: _parseOptInt(json['orderId']),
      orderType: _parseOptInt(json['orderType']),
      orderTitle: json['orderTitle']?.toString() ?? '',
      orderCurrencyCode: json['orderCurrencyCode']?.toString() ?? 'CNY',
      orderExpectedVersion: _parseOptInt(json['orderExpectedVersion']),
      orderActionCode: json['orderActionCode']?.toString(),
      omittedAttachmentCount:
          _parseOptInt(json['omittedAttachmentCount']) ?? 0,
    );
  }

  final bool isEditSlot;
  final int billType;
  final int? editingBillId;
  final String mainExpression;
  final DecimalMoney? untouchedMainHistoricalAmount;
  final bool isMainAmountTouched;
  final bool isMultiSplitMode;
  final List<QuickAddSplitRowDraft> splitRows;
  final int? selectedPrimaryCategoryId;
  final String selectedPrimaryCategoryName;
  final int? selectedAccountId;
  final String fallbackAccountName;
  final String fallbackAccountCurrency;
  final int? selectedToAccountId;
  final String fallbackToAccountName;
  final String fallbackToAccountCurrency;
  final String transferConvertedAmountExpression;
  final DecimalMoney? untouchedTransferConvertedAmount;
  final bool isTransferConvertedAmountTouched;
  final int? originalEditAccountId;
  final int? originalEditToAccountId;
  final int? selectedPayeeId;
  final List<int> selectedTagIds;
  final List<int> selectedMemberIds;
  final bool discountEnabled;
  final String discountExpression;
  final DecimalMoney? untouchedDiscountHistoricalAmount;
  final bool isDiscountAmountTouched;
  final int? discountCategoryId;
  final String discountRemark;
  final bool feeEnabled;
  final String feeExpression;
  final DecimalMoney? untouchedFeeHistoricalAmount;
  final bool isFeeAmountTouched;
  final int? feeCategoryId;
  final String feeRemark;
  final int transferExtraAccountSide;
  final List<QuickAddExtraItemDraft>? extraExplicitItemsOverride;
  final String customTitle;
  final bool hasExplicitCustomTitle;
  final String remark;
  final String tradeTime;
  final bool confirm;
  final bool include;
  final int? orderId;
  final int? orderType;
  final String orderTitle;
  final String orderCurrencyCode;
  final int? orderExpectedVersion;
  final String? orderActionCode;
  final int omittedAttachmentCount;

  Map<String, Object?> toJson() => <String, Object?>{
        'billType': billType,
        'confirm': confirm,
        'customTitle': customTitle,
        'discountCategoryId': discountCategoryId,
        'discountEnabled': discountEnabled,
        'discountExpression': discountExpression,
        'discountRemark': discountRemark,
        'editingBillId': editingBillId,
        'extraExplicitItemsOverride': extraExplicitItemsOverride
            ?.map(
              (QuickAddExtraItemDraft e) => <String, Object?>{
                'accountSide': e.accountSide,
                'categoryId': e.categoryId,
                'extraId': e.extraId,
                'extraType': e.extraType,
                'isAmountTouched': e.isAmountTouched,
                'originalHistoricalAmount': e.originalHistoricalAmount
                    ?.toWirePreservingHistoricalScale(),
                'rawExpression': e.rawExpression,
                'remark': e.remark,
              },
            )
            .toList(growable: false),
        'fallbackAccountCurrency': fallbackAccountCurrency,
        'fallbackAccountName': fallbackAccountName,
        'fallbackToAccountCurrency': fallbackToAccountCurrency,
        'fallbackToAccountName': fallbackToAccountName,
        'feeCategoryId': feeCategoryId,
        'feeEnabled': feeEnabled,
        'feeExpression': feeExpression,
        'feeRemark': feeRemark,
        'hasExplicitCustomTitle': hasExplicitCustomTitle,
        'include': include,
        'isDiscountAmountTouched': isDiscountAmountTouched,
        'isEditSlot': isEditSlot,
        'isFeeAmountTouched': isFeeAmountTouched,
        'isMainAmountTouched': isMainAmountTouched,
        'isMultiSplitMode': isMultiSplitMode,
        'isTransferConvertedAmountTouched': isTransferConvertedAmountTouched,
        'mainExpression': mainExpression,
        'omittedAttachmentCount': omittedAttachmentCount,
        'orderActionCode': orderActionCode,
        'orderCurrencyCode': orderCurrencyCode,
        'orderExpectedVersion': orderExpectedVersion,
        'orderId': orderId,
        'orderTitle': orderTitle,
        'orderType': orderType,
        'originalEditAccountId': originalEditAccountId,
        'originalEditToAccountId': originalEditToAccountId,
        'remark': remark,
        'selectedAccountId': selectedAccountId,
        'selectedMemberIds': selectedMemberIds,
        'selectedPayeeId': selectedPayeeId,
        'selectedPrimaryCategoryId': selectedPrimaryCategoryId,
        'selectedPrimaryCategoryName': selectedPrimaryCategoryName,
        'selectedTagIds': selectedTagIds,
        'selectedToAccountId': selectedToAccountId,
        'splitRows': splitRows
            .map(
              (QuickAddSplitRowDraft r) => <String, Object?>{
                'categoryId': r.categoryId,
                'categoryName': r.categoryName,
                'isAmountTouched': r.isAmountTouched,
                'originalHistoricalAmount': r.originalHistoricalAmount
                    ?.toWirePreservingHistoricalScale(),
                'rawExpression': r.rawExpression,
                'rowId': r.rowId,
              },
            )
            .toList(growable: false),
        'tradeTime': tradeTime,
        'transferConvertedAmountExpression': transferConvertedAmountExpression,
        'transferExtraAccountSide': transferExtraAccountSide,
        'untouchedDiscountHistoricalAmount': untouchedDiscountHistoricalAmount
            ?.toWirePreservingHistoricalScale(),
        'untouchedFeeHistoricalAmount':
            untouchedFeeHistoricalAmount?.toWirePreservingHistoricalScale(),
        'untouchedMainHistoricalAmount':
            untouchedMainHistoricalAmount?.toWirePreservingHistoricalScale(),
        'untouchedTransferConvertedAmount': untouchedTransferConvertedAmount
            ?.toWirePreservingHistoricalScale(),
      };

  /// 计算草稿预览主金额（供双槽草稿卡、同槽覆盖仲裁 `↔ 变更明细` 与访客只读备忘脱敏格式化使用）。
  DecimalMoney get previewMoney {
    if (!isMainAmountTouched && untouchedMainHistoricalAmount != null) {
      return untouchedMainHistoricalAmount!;
    }
    const ExpressionAstEvaluator evaluator = ExpressionAstEvaluator();
    if (isMultiSplitMode && splitRows.isNotEmpty) {
      Decimal sum = Decimal.zero;
      for (final QuickAddSplitRowDraft r in splitRows) {
        if (!r.isAmountTouched && r.originalHistoricalAmount != null) {
          sum += r.originalHistoricalAmount!.value;
        } else {
          final ExpressionEvalResult ev = evaluator.evaluate(r.rawExpression);
          if (ev.isSuccess && ev.roundedMoney != null) {
            sum += ev.roundedMoney!.value;
          }
        }
      }
      return DecimalMoney(sum);
    }
    final ExpressionEvalResult ev = evaluator.evaluate(mainExpression);
    return ev.roundedMoney ?? DecimalMoney.zero;
  }

  String get effectiveCategoryDisplay {
    if (billType == 3) {
      return '内部转账';
    }
    if (isMultiSplitMode && splitRows.isNotEmpty) {
      final List<String> names = splitRows
          .map((QuickAddSplitRowDraft r) =>
              r.categoryName.isNotEmpty ? r.categoryName : '#${r.categoryId ?? "-"}')
          .toList(growable: false);
      return names.join('+');
    }
    if (selectedPrimaryCategoryName.trim().isNotEmpty) {
      return selectedPrimaryCategoryName.trim();
    }
    if (selectedPrimaryCategoryId != null) {
      return '分类#$selectedPrimaryCategoryId';
    }
    return '未选分类';
  }

  String get effectiveAccountDisplay {
    if (fallbackAccountName.trim().isNotEmpty) {
      return fallbackAccountName.trim();
    }
    if (selectedAccountId != null) {
      return '账户#$selectedAccountId';
    }
    return '无资金账户';
  }

  String get effectiveTitleDisplay {
    if (customTitle.trim().isNotEmpty) {
      return customTitle.trim();
    }
    if (effectiveCategoryDisplay != '未选分类') {
      return effectiveCategoryDisplay;
    }
    return BillTypeCapability.registry[billType]?.labelZh ?? '草稿';
  }

  String effectiveTitleDisplayForLocale(String languageCode) {
    if (!languageCode.toLowerCase().startsWith('en')) {
      return effectiveTitleDisplay;
    }
    if (customTitle.trim().isNotEmpty) {
      return customTitle.trim();
    }
    if (billType == 3) {
      return 'Transfer';
    }
    if (selectedPrimaryCategoryName.trim().isNotEmpty) {
      return selectedPrimaryCategoryName.trim();
    }
    if (selectedPrimaryCategoryId != null) {
      return 'Category #$selectedPrimaryCategoryId';
    }
    return BillTypeCapability.registry[billType]?.labelEn ?? 'Draft';
  }

  String get effectiveCurrencyCode {
    if (fallbackAccountCurrency.trim().isNotEmpty) {
      return fallbackAccountCurrency.trim().toUpperCase();
    }
    if (orderCurrencyCode.trim().isNotEmpty) {
      return orderCurrencyCode.trim().toUpperCase();
    }
    return 'CNY';
  }

  /// 生成供访客只读冻结态「预览备忘 / 复制全部备忘」使用的脱敏感知摘要文本。
  String buildReadOnlyMemoText(
    AmountPrivacyMasker masker, {
    String bookLabel = '',
    String languageCode = 'zh',
  }) {
    if (languageCode.toLowerCase().startsWith('en')) {
      final String typeLabelEn =
          BillTypeCapability.registry[billType]?.labelEn ?? 'Entry';
      final String sym =
          QuickAddEquationSummary.currencySymbolForIso(effectiveCurrencyCode);
      final String amtText = masker.formatMoney(
        previewMoney,
        currencyPrefix: sym,
        spaceAfterPrefix: false,
      );
      final String accEn = fallbackAccountName.trim().isNotEmpty
          ? fallbackAccountName.trim()
          : (selectedAccountId != null
              ? 'Account #$selectedAccountId'
              : 'No Account');
      final List<String> partsEn = <String>[
        if (bookLabel.isNotEmpty) 'Ledger: $bookLabel',
        'Type: $typeLabelEn${isEditSlot && editingBillId != null ? " (Edit #$editingBillId)" : " (New)"}',
        'Title: ${effectiveTitleDisplayForLocale("en")}',
        'Account: $accEn',
        'Amount: $amtText $effectiveCurrencyCode',
        if (remark.trim().isNotEmpty) 'Note: ${remark.trim()}',
        if (omittedAttachmentCount > 0)
          'Pending attachments: $omittedAttachmentCount',
      ];
      return partsEn.join(' · ');
    }
    final String typeLabel =
        BillTypeCapability.registry[billType]?.labelZh ?? '记账';
    final String sym =
        QuickAddEquationSummary.currencySymbolForIso(effectiveCurrencyCode);
    final String amtText = masker.formatMoney(
      previewMoney,
      currencyPrefix: sym,
      spaceAfterPrefix: false,
    );
    final List<String> parts = <String>[
      if (bookLabel.isNotEmpty) '账本：$bookLabel',
      '类型：$typeLabel${isEditSlot && editingBillId != null ? " (编辑 #$editingBillId)" : " (新建)"}',
      '标题：$effectiveTitleDisplay',
      if (billType != 3) '分类：$effectiveCategoryDisplay',
      '账户：$effectiveAccountDisplay',
      '金额：$amtText $effectiveCurrencyCode',
      if (remark.trim().isNotEmpty) '备注：${remark.trim()}',
      if (omittedAttachmentCount > 0)
        '待补传票据：$omittedAttachmentCount 件（草稿箱不存裸图字节）',
    ];
    return parts.join(' · ');
  }

  @override
  List<Object?> get props => <Object?>[
        isEditSlot,
        billType,
        editingBillId,
        mainExpression,
        untouchedMainHistoricalAmount,
        isMainAmountTouched,
        isMultiSplitMode,
        splitRows,
        selectedPrimaryCategoryId,
        selectedAccountId,
        selectedToAccountId,
        transferConvertedAmountExpression,
        selectedPayeeId,
        selectedTagIds,
        selectedMemberIds,
        discountEnabled,
        discountExpression,
        discountCategoryId,
        feeEnabled,
        feeExpression,
        feeCategoryId,
        customTitle,
        remark,
        tradeTime,
        confirm,
        include,
        orderId,
        orderActionCode,
      ];
}

/// 同槽已有旧草稿时产生新脏数据的不透明高对比仲裁卡模型（对齐《卷 A-02 §4.3 #2》与门禁 `G-M3-03`）。
@immutable
class QuickAddOverwriteArbitrationRequest extends Equatable {
  const QuickAddOverwriteArbitrationRequest({
    required this.slotKey,
    required this.previousRecord,
    required this.previousSnapshot,
    required this.candidateRecord,
    required this.candidateSnapshot,
  });

  final DraftSlotKey slotKey;
  final EncryptedDraftRecord previousRecord;
  final QuickAddDraftFormSnapshot previousSnapshot;
  final EncryptedDraftRecord candidateRecord;
  final QuickAddDraftFormSnapshot candidateSnapshot;

  /// 构建遵守 `AmountMaskCubit` 掩码的双向对比串（以 `↔ 变更明细：` 开头，0 明文数字泄漏）。
  String buildBidirectionalDiffLine(
    AmountPrivacyMasker masker, {
    String languageCode = 'zh',
  }) {
    if (languageCode.toLowerCase().startsWith('en')) {
      final List<String> diffsEn = <String>[];
      final String prevTypeEn =
          BillTypeCapability.registry[previousSnapshot.billType]?.labelEn ?? '';
      final String nextTypeEn =
          BillTypeCapability.registry[candidateSnapshot.billType]?.labelEn ?? '';
      if (prevTypeEn != nextTypeEn) {
        diffsEn.add('Type "$prevTypeEn → $nextTypeEn"');
      }
      if (previousSnapshot.previewMoney != candidateSnapshot.previewMoney ||
          previousSnapshot.mainExpression != candidateSnapshot.mainExpression) {
        final String prevSym = QuickAddEquationSummary.currencySymbolForIso(
          previousSnapshot.effectiveCurrencyCode,
        );
        final String nextSym = QuickAddEquationSummary.currencySymbolForIso(
          candidateSnapshot.effectiveCurrencyCode,
        );
        final String prevAmt = masker.formatMoney(
          previousSnapshot.previewMoney,
          currencyPrefix: prevSym,
          spaceAfterPrefix: false,
        );
        final String nextAmt = masker.formatMoney(
          candidateSnapshot.previewMoney,
          currencyPrefix: nextSym,
          spaceAfterPrefix: false,
        );
        diffsEn.add('Amount "$prevAmt → $nextAmt"');
      }
      if (previousSnapshot.remark.trim() != candidateSnapshot.remark.trim()) {
        final String pRem = previousSnapshot.remark.trim().isEmpty
            ? 'Empty'
            : previousSnapshot.remark.trim();
        final String nRem = candidateSnapshot.remark.trim().isEmpty
            ? 'Empty'
            : candidateSnapshot.remark.trim();
        diffsEn.add('Note "$pRem → $nRem"');
      }
      if (diffsEn.isEmpty) {
        diffsEn.add('Draft options updated');
      }
      return '↔ Changes: ${diffsEn.join(" · ")}';
    }
    final List<String> diffs = <String>[];

    final String prevType =
        BillTypeCapability.registry[previousSnapshot.billType]?.labelZh ?? '';
    final String nextType =
        BillTypeCapability.registry[candidateSnapshot.billType]?.labelZh ?? '';
    if (prevType != nextType) {
      diffs.add('类型「$prevType → $nextType」');
    }

    if (previousSnapshot.effectiveCategoryDisplay !=
        candidateSnapshot.effectiveCategoryDisplay) {
      diffs.add(
        '分类「${previousSnapshot.effectiveCategoryDisplay} → ${candidateSnapshot.effectiveCategoryDisplay}」',
      );
    }

    if (previousSnapshot.effectiveAccountDisplay !=
        candidateSnapshot.effectiveAccountDisplay) {
      diffs.add(
        '账户「${previousSnapshot.effectiveAccountDisplay} → ${candidateSnapshot.effectiveAccountDisplay}」',
      );
    }

    if (previousSnapshot.previewMoney != candidateSnapshot.previewMoney ||
        previousSnapshot.mainExpression != candidateSnapshot.mainExpression) {
      final String prevSym = QuickAddEquationSummary.currencySymbolForIso(
        previousSnapshot.effectiveCurrencyCode,
      );
      final String nextSym = QuickAddEquationSummary.currencySymbolForIso(
        candidateSnapshot.effectiveCurrencyCode,
      );
      final String prevAmt = masker.formatMoney(
        previousSnapshot.previewMoney,
        currencyPrefix: prevSym,
        spaceAfterPrefix: false,
      );
      final String nextAmt = masker.formatMoney(
        candidateSnapshot.previewMoney,
        currencyPrefix: nextSym,
        spaceAfterPrefix: false,
      );
      diffs.add('金额「$prevAmt → $nextAmt」');
    }

    if (previousSnapshot.effectiveTitleDisplay !=
        candidateSnapshot.effectiveTitleDisplay) {
      diffs.add(
        '标题「${previousSnapshot.effectiveTitleDisplay} → ${candidateSnapshot.effectiveTitleDisplay}」',
      );
    }

    if (previousSnapshot.remark.trim() != candidateSnapshot.remark.trim()) {
      final String pRem = previousSnapshot.remark.trim().isEmpty
          ? '无备注'
          : previousSnapshot.remark.trim();
      final String nRem = candidateSnapshot.remark.trim().isEmpty
          ? '无备注'
          : candidateSnapshot.remark.trim();
      diffs.add('备注「$pRem → $nRem」');
    }

    if (diffs.isEmpty) {
      diffs.add('草稿附加选项已更新');
    }
    return '↔ 变更明细：${diffs.join(" · ")}';
  }

  @override
  List<Object?> get props =>
      <Object?>[slotKey, previousRecord, candidateRecord];
}

/// 四项归航预检综合结果（对齐《卷 C-01 §8.2 图 8B》）。
@immutable
class QuickAddHomingPrecheckReport extends Equatable {
  QuickAddHomingPrecheckReport({
    required this.isVisitorFrozen,
    List<HomingPrecheckFailureItem> failures =
        const <HomingPrecheckFailureItem>[],
    this.refreshedOrderContext,
  }) : failures = List<HomingPrecheckFailureItem>.unmodifiable(failures);

  final bool isVisitorFrozen;
  final List<HomingPrecheckFailureItem> failures;
  final FinanceOrderQuickAddContextDto? refreshedOrderContext;

  bool get passedAllFour => !isVisitorFrozen && failures.isEmpty;

  Set<int> get invalidCategoryIds => failures
      .where((HomingPrecheckFailureItem f) => f.invalidCategoryId != null)
      .map((HomingPrecheckFailureItem f) => f.invalidCategoryId!)
      .toSet();

  Set<int> get invalidAccountIds => failures
      .where((HomingPrecheckFailureItem f) => f.invalidAccountId != null)
      .map((HomingPrecheckFailureItem f) => f.invalidAccountId!)
      .toSet();

  @override
  List<Object?> get props =>
      <Object?>[isVisitorFrozen, failures, refreshedOrderContext];
}

/// 四项归航预检纯评估器（对齐《卷 C-01 §8.2 图 8B》与《卷 A-02 §4.3 #2》）。
@immutable
final class QuickAddHomingPreflightEvaluator {
  const QuickAddHomingPreflightEvaluator();

  QuickAddHomingPrecheckReport evaluate({
    required QuickAddDraftFormSnapshot draft,
    required GroupBookHomingGovernanceSnapshot governance,
    required BookFilterDictionariesSnapshot dictionaries,
    required GroupQuickAddAccountsSnapshot accountsSnapshot,
    FinanceOrderQuickAddContextDto? liveOrderContext,
    String? orderFetchError,
  }) {
    // 若用户在目标分组已降级为 VISITOR (3)，直接转入 VisitorFrozenReadOnly 只读冻结保护
    if (governance.isVisitorReadOnly) {
      return QuickAddHomingPrecheckReport(isVisitorFrozen: true);
    }

    final List<HomingPrecheckFailureItem> failures =
        <HomingPrecheckFailureItem>[];

    // ── 预检 ①：分组与账本写权限及启用非回收站状态 ──
    if (!governance.hasBookWritePermission) {
      failures.add(
        HomingPrecheckFailureItem(
          dimension: HomingPrecheckDimension.groupBookWriteOrActive,
          reasonZh: '当前账号在目标分组 (#${governance.groupId}) 已无记账写权限',
        ),
      );
    } else if (!governance.groupEnabled) {
      failures.add(
        HomingPrecheckFailureItem(
          dimension: HomingPrecheckDimension.groupBookWriteOrActive,
          reasonZh: '目标财务分组「${governance.groupName.isNotEmpty ? governance.groupName : "#${governance.groupId}"}」已停用',
        ),
      );
    } else if (!governance.bookExists || governance.bookInRecycleBin) {
      failures.add(
        HomingPrecheckFailureItem(
          dimension: HomingPrecheckDimension.groupBookWriteOrActive,
          reasonZh: '目标账本「${governance.bookName.isNotEmpty ? governance.bookName : "#${governance.bookId}"}」已移入回收站或不存在',
        ),
      );
    } else if (!governance.bookEnabled) {
      failures.add(
        HomingPrecheckFailureItem(
          dimension: HomingPrecheckDimension.groupBookWriteOrActive,
          reasonZh: '目标账本「${governance.bookName.isNotEmpty ? governance.bookName : "#${governance.bookId}"}」已停用',
        ),
      );
    }

    // 解析关联单据动作能力以确定精确分类树与资金账户方向
    OrderActionCapability? resolvedOrderAction;
    if (draft.orderId != null &&
        draft.orderActionCode != null &&
        draft.orderActionCode!.trim().isNotEmpty) {
      final int ordType = liveOrderContext?.orderType ?? draft.orderType ?? 1;
      resolvedOrderAction = OrderActionCapability.lookup(
        orderType: ordType,
        actionCode: draft.orderActionCode!.trim(),
      );
    }
    final BillTypeCapability billCap = BillTypeCapability.of(draft.billType);
    final CategoryTreeDomain catDomain =
        resolvedOrderAction?.categoryTreeDomain ?? billCap.categoryTreeDomain;
    final CategoryTypeEnum? requiredCatTree = switch (catDomain) {
      CategoryTreeDomain.none => null,
      CategoryTreeDomain.expense => CategoryTypeEnum.expense,
      CategoryTreeDomain.income => CategoryTypeEnum.income,
    };
    final bool isWriteOff =
        resolvedOrderAction?.forbidsAccountSelection == true;

    // ── 预检 ②：分类有效性（存在、启用未进回收站、收支分类树方向匹配且为有效末级分类） ──
    if (requiredCatTree != null) {
      final Map<int, FilterDictionaryOptionDto> activeCatsById =
          <int, FilterDictionaryOptionDto>{
            for (final FilterDictionaryOptionDto c in dictionaries.categories)
              if (c.enable) c.id: c,
          };

      void checkCategoryId(int? catId, {required String slotLabel}) {
        if (catId == null || catId <= 0) {
          failures.add(
            HomingPrecheckFailureItem(
              dimension: HomingPrecheckDimension.categoryValidity,
              reasonZh: '$slotLabel未绑定有效分类，请重新选择',
            ),
          );
          return;
        }
        final FilterDictionaryOptionDto? found = activeCatsById[catId];
        if (found == null) {
          failures.add(
            HomingPrecheckFailureItem(
              dimension: HomingPrecheckDimension.categoryValidity,
              invalidCategoryId: catId,
              reasonZh:
                  '$slotLabel（#$catId）已被移入回收站、停用或删除，请重新选择有效分类',
            ),
          );
          return;
        }
        if (found.categoryType != null &&
            found.categoryType != requiredCatTree) {
          failures.add(
            HomingPrecheckFailureItem(
              dimension: HomingPrecheckDimension.categoryValidity,
              invalidCategoryId: catId,
              reasonZh:
                  '$slotLabel「${found.name}」不属于当前流水所需的${requiredCatTree == CategoryTypeEnum.income ? "收入" : "支出"}分类树',
            ),
          );
          return;
        }
        if (!found.isLeaf) {
          failures.add(
            HomingPrecheckFailureItem(
              dimension: HomingPrecheckDimension.categoryValidity,
              invalidCategoryId: catId,
              reasonZh: '$slotLabel「${found.name}」已新增子分类不再是末级分类，请改选末级子分类',
            ),
          );
        }
      }

      if (draft.isMultiSplitMode && draft.splitRows.isNotEmpty) {
        for (int i = 0; i < draft.splitRows.length; i++) {
          checkCategoryId(
            draft.splitRows[i].categoryId,
            slotLabel: '拆分第 ${i + 1} 行分类',
          );
        }
      } else {
        final String label = draft.selectedPrimaryCategoryName.isNotEmpty
            ? '原选分类「${draft.selectedPrimaryCategoryName}」'
            : '原选主分类';
        checkCategoryId(draft.selectedPrimaryCategoryId, slotLabel: label);
      }

      // 支出附加费 extras.categoryId 同步执行分类有效性预检
      if (draft.billType == 1 && draft.orderId == null) {
        if (draft.extraExplicitItemsOverride != null) {
          for (final QuickAddExtraItemDraft ex
              in draft.extraExplicitItemsOverride!) {
            checkCategoryId(ex.categoryId, slotLabel: '附加费分类');
          }
        } else {
          if (draft.discountEnabled &&
              draft.discountExpression.trim().isNotEmpty) {
            checkCategoryId(draft.discountCategoryId, slotLabel: '优惠所属分类');
          }
          if (draft.feeEnabled && draft.feeExpression.trim().isNotEmpty) {
            checkCategoryId(draft.feeCategoryId, slotLabel: '手续费所属分类');
          }
        }
      }
    }

    // ── 预检 ③：账户与精确资金方向权限（及单据 V2 同币种）有效性 ──
    if (!isWriteOff) {
      final int directionBillType =
          resolvedOrderAction?.mappedBillType ?? draft.billType;

      void checkAccount({
        required int? accountId,
        required String fallbackName,
        required bool isTransferTarget,
      }) {
        final String roleTitle = isTransferTarget ? '转入目标账户' : '原选资金账户';
        if (accountId == null || accountId <= 0) {
          failures.add(
            HomingPrecheckFailureItem(
              dimension: HomingPrecheckDimension.accountDirectionOrCurrency,
              isTransferTargetAccount: isTransferTarget,
              reasonZh: '$roleTitle未选择，请选择可用账户',
            ),
          );
          return;
        }
        final EnabledAccountOptionDto? activeAcc = accountsSnapshot
            .enabledAccounts
            .cast<EnabledAccountOptionDto?>()
            .firstWhere(
              (EnabledAccountOptionDto? a) => a?.accountId == accountId,
              orElse: () => null,
            );
        final EnabledAccountOptionDto? knownAcc =
            activeAcc ?? accountsSnapshot.allKnownAccountsById[accountId];
        final String displayName = (knownAcc?.accountName.isNotEmpty ?? false)
            ? knownAcc!.accountName
            : (fallbackName.isNotEmpty ? fallbackName : '#$accountId');

        if (knownAcc == null) {
          failures.add(
            HomingPrecheckFailureItem(
              dimension: HomingPrecheckDimension.accountDirectionOrCurrency,
              invalidAccountId: accountId,
              isTransferTargetAccount: isTransferTarget,
              reasonZh: '$roleTitle「$displayName」已删除或移入回收站，请重新选择有效账户',
            ),
          );
          return;
        }
        if (knownAcc.recycleBin) {
          failures.add(
            HomingPrecheckFailureItem(
              dimension: HomingPrecheckDimension.accountDirectionOrCurrency,
              invalidAccountId: accountId,
              isTransferTargetAccount: isTransferTarget,
              reasonZh: '$roleTitle「$displayName」已移入账户回收站，请重新选择有效账户',
            ),
          );
          return;
        }
        if (!knownAcc.enable || activeAcc == null) {
          failures.add(
            HomingPrecheckFailureItem(
              dimension: HomingPrecheckDimension.accountDirectionOrCurrency,
              invalidAccountId: accountId,
              isTransferTargetAccount: isTransferTarget,
              reasonZh: '$roleTitle「$displayName」已停用，请重新选择启用账户',
            ),
          );
          return;
        }
        if (!knownAcc.supportsQuickAddDirection(
          directionBillType,
          isTransferTarget: isTransferTarget,
        )) {
          final String permName =
              EnabledAccountOptionDto.requiredPermissionLabelZh(
            directionBillType,
            isTransferTarget: isTransferTarget,
          );
          failures.add(
            HomingPrecheckFailureItem(
              dimension: HomingPrecheckDimension.accountDirectionOrCurrency,
              invalidAccountId: accountId,
              isTransferTargetAccount: isTransferTarget,
              reasonZh: '$roleTitle「$displayName」已关闭「$permName」权限，请重新选择合法账户',
            ),
          );
          return;
        }

        // 单据 V2 分录额外强校验：账户币种必须与单据币种一致
        if (draft.orderId != null) {
          final String expectedOrderCurrency =
              (liveOrderContext?.currencyCode ?? draft.orderCurrencyCode)
                  .trim()
                  .toUpperCase();
          if (expectedOrderCurrency.isNotEmpty &&
              knownAcc.currencyCode.trim().toUpperCase() !=
                  expectedOrderCurrency) {
            failures.add(
              HomingPrecheckFailureItem(
                dimension: HomingPrecheckDimension.accountDirectionOrCurrency,
                invalidAccountId: accountId,
                isTransferTargetAccount: isTransferTarget,
                reasonZh:
                    '$roleTitle「$displayName」(${knownAcc.currencyCode}) 与关联单据币种 ($expectedOrderCurrency) 不一致',
              ),
            );
          }
        }
      }

      checkAccount(
        accountId: draft.selectedAccountId,
        fallbackName: draft.fallbackAccountName,
        isTransferTarget: false,
      );
      if (draft.billType == 3) {
        checkAccount(
          accountId: draft.selectedToAccountId,
          fallbackName: draft.fallbackToAccountName,
          isTransferTarget: true,
        );
      }
    }

    // ── 预检 ④：关联单据 V2 最新状态、核对门控、白名单动作与 expectedVersion 刷新 ──
    if (draft.orderId != null) {
      if (liveOrderContext == null) {
        failures.add(
          HomingPrecheckFailureItem(
            dimension: HomingPrecheckDimension.orderV2StatusOrAction,
            invalidOrderId: draft.orderId,
            reasonZh:
                '关联单据 #${draft.orderId} 不存在或无法读取（${orderFetchError ?? "已删除"}）',
          ),
        );
      } else {
        if (liveOrderContext.status != 100 && liveOrderContext.status != 200) {
          failures.add(
            HomingPrecheckFailureItem(
              dimension: HomingPrecheckDimension.orderV2StatusOrAction,
              invalidOrderId: draft.orderId,
              reasonZh:
                  '关联单据 #${draft.orderId} 已归档关闭，无法继续记入新明细',
            ),
          );
        } else if (liveOrderContext.reconciliationStatus != 'READY' ||
            liveOrderContext.pendingAmount == null) {
          failures.add(
            HomingPrecheckFailureItem(
              dimension: HomingPrecheckDimension.orderV2StatusOrAction,
              invalidOrderId: draft.orderId,
              reasonZh:
                  '关联单据 #${draft.orderId} 当前处于待核对只读锁定态 (${liveOrderContext.reconciliationStatus})',
            ),
          );
        } else if (draft.orderActionCode != null &&
            draft.orderActionCode!.trim().isNotEmpty &&
            !liveOrderContext.allowedEntryActions.contains(
              draft.orderActionCode!.trim(),
            )) {
          failures.add(
            HomingPrecheckFailureItem(
              dimension: HomingPrecheckDimension.orderV2StatusOrAction,
              invalidOrderId: draft.orderId,
              reasonZh:
                  '单据 #${draft.orderId} 状态流转后原动作「${draft.orderActionCode}」已移出允许动作白名单',
            ),
          );
        }
      }
    }

    return QuickAddHomingPrecheckReport(
      isVisitorFrozen: false,
      failures: failures,
      refreshedOrderContext: liveOrderContext,
    );
  }
}

/// 底层写请求或幂等重放网络响应精确五分流分类枚举（严格对齐《卷 C-01 §8.4 图 8D》与门禁 `G-M3-04`）。
enum PendingWireOutcomeKind {
  /// 唯一合法清锁终态：`HTTP 200` + 非截断合法 JSON 对象 + `ResponseDTO.code == 0` +（`ADD` 时 `billId > 0`）。
  lockClearedDone,

  /// 暂态未决保原锁退避重试：超时、断连、`HTTP 5xx`、或 `HTTP 200` 但空包 / 半截损坏 JSON / `code == 500` / `code == 108` / `ADD` 缺有效正整数 `billId`。
  replayDeferredRetry,

  /// 同 `requestId` 异构 JSON 或附件摘要冲突（`code == 28016` / `30016`）：立即停止自动重放转人工冲突裁决。
  replayConflictManual,

  /// 单据 V2 乐观锁版本冲突（`code == 30011`）：转 `OrderCasArbitration` 差异复核。
  orderCasConflict,

  /// 确定性前置业务拒绝（`103` 参数非法、`101/403` 权限拒绝、关联账户/分类已停用删除等）：服务端未入账，销毁旧未决锁退回编辑器改稿并换新 UUIDv4 `requestId`。
  replayRejectedEditable,
}

/// 单次普通流水或单据 V2 分录网络写尝试精确分类结果。
@immutable
class PendingWireAttemptResult extends Equatable {
  const PendingWireAttemptResult({
    required this.kind,
    this.billId,
    this.updatedOrderVersion,
    this.idempotentReplayed = false,
    this.billLifecycle = BillLifecycleHeader.active,
    this.bizCode,
    this.errorMessage = '',
  });

  final PendingWireOutcomeKind kind;
  final int? billId;
  final int? updatedOrderVersion;
  final bool idempotentReplayed;
  final BillLifecycleHeader billLifecycle;
  final int? bizCode;
  final String errorMessage;

  @override
  List<Object?> get props => <Object?>[
        kind,
        billId,
        updatedOrderVersion,
        idempotentReplayed,
        billLifecycle,
        bizCode,
        errorMessage,
      ];
}

/// `G-M3-04` 响应终态严格裁决器（彻底杜绝 `HTTP 200` 携带 `code == 500` 或截断坏 JSON 误入 `LockClearedDone` 清锁！）。
@immutable
final class PendingWireOutcomeClassifier {
  const PendingWireOutcomeClassifier();

  /// 实例委托入口（满足工程规范并支持测试替身注入）。
  PendingWireAttemptResult classify({
    required FortuneApiResponse<Object?> resp,
    required PendingActionType actionType,
    int? existingBillId,
  }) => classifyNormalBillResponse(
    resp: resp,
    actionType: actionType,
    existingBillId: existingBillId,
  );

  /// 对普通流水 `POST /fortune/bill/add` 或 `PUT /fortune/bill/modify` 的 `FortuneApiResponse` 执行严格清锁准入裁决。
  static PendingWireAttemptResult classifyNormalBillResponse({
    required FortuneApiResponse<Object?> resp,
    required PendingActionType actionType,
    int? existingBillId,
  }) {
    final BillLifecycleHeader lifecycle =
        resp.billLifecycle ?? BillLifecycleHeader.active;

    // 【工程约束 / 防误报】1. 凡非 HTTP 200 或非标准 ResponseDTO JSON 信封（包括反向代理/WAF 返回的
    // HTTP 401/403 {"error":"unauthorized"}、{"msg":"forbidden"}、HTML 错误页或半截截断 JSON），
    // 无法确证远端真实入账或鉴权终态，一律强制保留原 requestId 未决锁，严禁销毁重发造成双记！
    if (resp.httpStatus != 200 || !resp.isValidJsonEnvelope) {
      return PendingWireAttemptResult(
        kind: PendingWireOutcomeKind.replayDeferredRetry,
        bizCode: resp.httpStatus != 200 ? resp.httpStatus : null,
        errorMessage: resp.httpStatus != 200
            ? '网络连接或登录验证暂时异常，已为您保留待确认记录，重新连接后可安全核对重试'
            : '服务器返回信息不完整，暂无法确认是否已入账，已保留待核对保护以免重复记账',
      );
    }

    // 3. HTTP 200 + 合法 JSON：按 ResponseDTO.code 严格分流
    final int code = resp.code;
    if (code == FortuneBizCodes.success) {
      if (actionType == PendingActionType.add) {
        final int? createdId = _extractPositiveBillId(resp.data);
        if (createdId == null || createdId <= 0) {
          return const PendingWireAttemptResult(
            kind: PendingWireOutcomeKind.replayDeferredRetry,
            errorMessage: '未能获取新账单编号，已保留待核对保护，请在流水列表中确认是否入账',
          );
        }
        return PendingWireAttemptResult(
          kind: PendingWireOutcomeKind.lockClearedDone,
          billId: createdId,
          idempotentReplayed: resp.idempotentReplayed,
          billLifecycle: lifecycle,
        );
      }
      final int modBillId = existingBillId ?? _extractPositiveBillId(resp.data) ?? 0;
      if (modBillId <= 0) {
        return const PendingWireAttemptResult(
          kind: PendingWireOutcomeKind.replayDeferredRetry,
          errorMessage: '未找到要修改的账单记录，已保留当前草稿',
        );
      }
      return PendingWireAttemptResult(
        kind: PendingWireOutcomeKind.lockClearedDone,
        billId: modBillId,
        idempotentReplayed: resp.idempotentReplayed,
        billLifecycle: lifecycle,
      );
    }

    // 专用幂等载荷冲突码 28016 / 30016 -> 停止自动重放，转人工冲突裁决
    if (code == FortuneBizCodes.billIdempotentPayloadConflict ||
        code == FortuneBizCodes.orderIdempotentPayloadConflict) {
      return PendingWireAttemptResult(
        kind: PendingWireOutcomeKind.replayConflictManual,
        bizCode: code,
        errorMessage: resp.message.isNotEmpty
            ? resp.message
            : '检测到提交内容在重试期间发生变动，已暂停自动提交以免重复记账',
      );
    }

    // 单据乐观锁版本冲突 30011
    if (code == 30011) {
      return PendingWireAttemptResult(
        kind: PendingWireOutcomeKind.orderCasConflict,
        bizCode: code,
        errorMessage:
            resp.message.isNotEmpty ? resp.message : '关联单据已被其他设备更新',
      );
    }

    // 待重认证或服务端内部暂态错误（106 未授权、107 令牌失效、108 缓存繁忙、102 限流、5xx 或负数网关码） -> 严禁清锁，保留原 requestId！
    if (code == FortuneBizCodes.noAuthorization ||
        code == FortuneBizCodes.invalidToken ||
        code == FortuneBizCodes.tokenProcessFailed ||
        code == FortuneBizCodes.rateLimited ||
        (code >= 500 && code < 600) ||
        code < 0) {
      final bool isAuthPending =
          code == FortuneBizCodes.noAuthorization ||
          code == FortuneBizCodes.invalidToken;
      return PendingWireAttemptResult(
        kind: PendingWireOutcomeKind.replayDeferredRetry,
        bizCode: code,
        errorMessage: isAuthPending
            ? '登录状态已过期，已为您保留待提交账单，重新登录后即可继续'
            : (resp.message.isNotEmpty
                ? '服务器繁忙：${resp.message}（已保留待提交记录，可安全重试）'
                : '服务器暂时繁忙，已保留待提交记录，稍后可安全重试'),
      );
    }

    // 确定性预校验业务拒绝（103 参数错误、101/403 权限拒绝、24xxx~29xxx 实体已停用/删除/类型非法） -> 销毁失效锁退回编辑器换新 requestId
    return PendingWireAttemptResult(
      kind: PendingWireOutcomeKind.replayRejectedEditable,
      bizCode: code,
      errorMessage: resp.message.isNotEmpty
          ? resp.message
          : '账单信息未通过核对，请检查后重新提交',
    );
  }

  /// 对称异常分类入口别名。
  static PendingWireAttemptResult classifyException(Object error) =>
      classifyThrownException(error);

  /// 对捕获到的网络/业务异常执行同构五分流裁决。
  static PendingWireAttemptResult classifyThrownException(Object error) {
    if (error is IdempotencyPayloadConflictException) {
      return PendingWireAttemptResult(
        kind: PendingWireOutcomeKind.replayConflictManual,
        bizCode: error.bizCode,
        errorMessage: error.message,
      );
    }
    if (error is FortuneSessionExpiredException) {
      return const PendingWireAttemptResult(
        kind: PendingWireOutcomeKind.replayDeferredRetry,
        bizCode: FortuneBizCodes.invalidToken,
        errorMessage: '登录状态已失效，请重新登录后继续确认入账',
      );
    }
    if (error is UnauthenticatedSessionException) {
      return const PendingWireAttemptResult(
        kind: PendingWireOutcomeKind.replayDeferredRetry,
        bizCode: FortuneBizCodes.noAuthorization,
        errorMessage: '请先重新登录账号，随后即可继续确认该笔账单',
      );
    }
    if (error is FortuneBusinessException) {
      final int code = error.bizCode;
      if (code == FortuneBizCodes.billIdempotentPayloadConflict ||
          code == FortuneBizCodes.orderIdempotentPayloadConflict) {
        return PendingWireAttemptResult(
          kind: PendingWireOutcomeKind.replayConflictManual,
          bizCode: code,
          errorMessage: error.message,
        );
      }
      if (code == FortuneBizCodes.orderOptimisticLockConflict) {
        return PendingWireAttemptResult(
          kind: PendingWireOutcomeKind.orderCasConflict,
          bizCode: code,
          errorMessage: error.message,
        );
      }
      if (code == FortuneBizCodes.noAuthorization ||
          code == FortuneBizCodes.invalidToken ||
          code == FortuneBizCodes.tokenProcessFailed ||
          code == FortuneBizCodes.rateLimited ||
          (code >= 500 && code < 600) ||
          code < 0) {
        final bool isAuthPending =
            code == FortuneBizCodes.noAuthorization ||
            code == FortuneBizCodes.invalidToken;
        return PendingWireAttemptResult(
          kind: PendingWireOutcomeKind.replayDeferredRetry,
          bizCode: code,
          errorMessage: isAuthPending
              ? '登录状态已过期：${error.message}（重新登录后可继续）'
              : error.message,
        );
      }
      return PendingWireAttemptResult(
        kind: PendingWireOutcomeKind.replayRejectedEditable,
        bizCode: code,
        errorMessage: error.message,
      );
    }
    if (error is RbacPermissionDeniedException) {
      return PendingWireAttemptResult(
        kind: PendingWireOutcomeKind.replayRejectedEditable,
        bizCode: 403,
        errorMessage: error.message,
      );
    }
    if (error is DioException) {
      final int? status = error.response?.statusCode;
      return PendingWireAttemptResult(
        kind: PendingWireOutcomeKind.replayDeferredRetry,
        bizCode: status,
        errorMessage: status == 401 || status == 403
            ? '网络网关连接未通过验证，已保留待提交账单，重新连接后可安全重试'
            : '弱网连接超时或响应中断，已加密锁定未决请求防止重复记账',
      );
    }
    return PendingWireAttemptResult(
      kind: PendingWireOutcomeKind.replayDeferredRetry,
      errorMessage: '网络传输未决 ($error)，已加密锁定未决请求防止重复记账',
    );
  }

  static int? _extractPositiveBillId(Object? rawData) {
    final int? parsed = switch (rawData) {
      final int v => v,
      final num v => v.toInt(),
      final String s => int.tryParse(s.trim()),
      final Map<Object?, Object?> m => _parseOptInt(m['billId'] ?? m['id']),
      _ => null,
    };
    return (parsed != null && parsed > 0) ? parsed : null;
  }
}

Map<String, Object?>? _asDraftMap(Object? raw) {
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

int? _parseOptInt(Object? raw) {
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
  final String s = raw.toString().trim().toLowerCase();
  if (s == 'true' || s == '1') {
    return true;
  }
  if (s == 'false' || s == '0') {
    return false;
  }
  return fallback;
}

DecimalMoney? _parseOptMoney(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String s = raw.toString().trim();
  if (s.isEmpty) {
    return null;
  }
  return DecimalMoney.tryParse(s);
}

List<int> _parseIntList(Object? raw) {
  if (raw is! Iterable) {
    return const <int>[];
  }
  final List<int> out = <int>[];
  for (final Object? item in raw) {
    final int? v = _parseOptInt(item);
    if (v != null && v > 0) {
      out.add(v);
    }
  }
  return out;
}

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/quick_add/data/quick_add_draft_and_recovery_models.dart';
import 'package:meta/meta.dart';

/// 服务端单笔流水金额绝对值硬上限：`999,999,999,999.99`（对齐 `DECIMAL(20,4)` 与业务防溢出门禁）。
final Decimal kMaxQuickAddAbsAmount = Decimal.parse('999999999999.99');

/// 流水普通备注最大长度：`512` 字符（对齐 `FortuneBillAddCommand.remark` `@Size(max = 512)`）。
const int kMaxBillRemarkLength = 512;

/// 附加费用备注最大长度：`255` 字符（对齐 `FortuneBillExtraAddCommand.remark` `@Size(max = 255)`）。
const int kMaxBillExtraRemarkLength = 255;

/// 编辑态存量票据附件条目（包装服务端 `FortuneFileVo` Base64 数据与「待移除 / 撤销移除」标记）。
///
/// 【工程约束 / 防误报】
/// 服务端 `PUT /fortune/bill/modify` 执行 `fortuneFileService.phyRemoveByBillId` + `batchAdd` 全量覆盖策略：
/// 若编辑态不把保留的旧附件解码回原始字节流放进 Multipart `files`，存量票据会被静默清空！
/// 因此每条未被标记移除（`!markedForRemoval`）的存量附件在保存时必须由 [BillAttachmentValidator.reassembleMultipartFiles]
/// 将 `vo.fileDataBase64` 无损解码为 `Uint8List` 并与新选文件合并上传。
@immutable
class RetainedExistingAttachment extends Equatable {
  const RetainedExistingAttachment({
    required this.vo,
    this.markedForRemoval = false,
  });

  final FortuneFileVo vo;
  final bool markedForRemoval;

  RetainedExistingAttachment copyWith({bool? markedForRemoval}) {
    return RetainedExistingAttachment(
      vo: vo,
      markedForRemoval: markedForRemoval ?? this.markedForRemoval,
    );
  }

  @override
  List<Object?> get props => <Object?>[vo, markedForRemoval];
}

/// 极速记账票据附件五重前置门禁与全量 PUT 旧附件 Base64 二进制重装器（严格对齐《卷 C-01 §2.3》与门禁 `G-M3-02`）。
@immutable
class BillAttachmentValidator {
  const BillAttachmentValidator();

  static const AttachmentConstraints _constraints = AttachmentConstraints();

  static const Map<String, String> _canonicalMimeByExtension =
      MultipartAttachmentReassembler.canonicalMimeByExtension;

  static const Set<String> _allowedExplicitMimes =
      MultipartAttachmentReassembler.allowedExplicitMimes;

  /// 校验单批次新选或合并后的附件列表（返回首个违规原因，合法返回 `null`）。
  ValidationFailure? validateCombinedDescriptors({
    required List<RetainedExistingAttachment> existingAttachments,
    required List<PickedAttachmentDescriptor> newAttachments,
  }) {
    final List<RetainedExistingAttachment> keptExisting = existingAttachments
        .where((RetainedExistingAttachment e) => !e.markedForRemoval)
        .toList(growable: false);

    final int totalCount = keptExisting.length + newAttachments.length;
    if (totalCount > AttachmentConstraints.maxAttachmentsPerOwner) {
      return ValidationFailure(
        '单笔最多上传 ${AttachmentConstraints.maxAttachmentsPerOwner} 个票据附件（当前保留 ${keptExisting.length} 个 + 新增 ${newAttachments.length} 个 = $totalCount 个）',
      );
    }

    int batchTotalBytes = 0;

    for (final RetainedExistingAttachment retained in keptExisting) {
      final Uint8List? decoded = retained.vo.tryDecodeBytes();
      if (decoded == null || decoded.isEmpty) {
        return ValidationFailure(
          '原有附件「${retained.vo.originalName}」内容无法读取，请移除后重新添加',
        );
      }
      final int effectiveSize = math.max(retained.vo.sizeBytes, decoded.length);
      final ValidationFailure? itemErr = _validateSingleEntry(
        fileName: retained.vo.originalName,
        sizeBytes: effectiveSize,
        rawMimeType: retained.vo.contentType,
        isExistingServerAttachment: true,
      );
      if (itemErr != null) {
        return itemErr;
      }
      batchTotalBytes += decoded.length;
      if (batchTotalBytes > AttachmentConstraints.maxBatchTotalAttachmentBytes) {
        return ValidationFailure(
          '单次提交全部附件原始总字节不能超过 18MB（当前累计 $batchTotalBytes bytes）',
        );
      }
    }

    for (final PickedAttachmentDescriptor picked in newAttachments) {
      final int effectiveSize = math.max(picked.sizeBytes, picked.bytes.length);
      if (picked.bytes.isEmpty || picked.sizeBytes <= 0) {
        return ValidationFailure('附件「${picked.fileName}」内容为空（0 字节）');
      }
      final ValidationFailure? itemErr = _validateSingleEntry(
        fileName: picked.fileName,
        sizeBytes: effectiveSize,
        rawMimeType: picked.mimeType,
      );
      if (itemErr != null) {
        return itemErr;
      }
      batchTotalBytes += effectiveSize;
      if (batchTotalBytes > AttachmentConstraints.maxBatchTotalAttachmentBytes) {
        return ValidationFailure(
          '单次提交全部附件原始总字节不能超过 18MB（当前累计 $batchTotalBytes bytes）',
        );
      }
    }

    return null;
  }

  /// 执行五重门禁校验并将「保留旧附件 Base64 解码字节 + 新选本地附件字节」合并组装为 Multipart `files` 分片序列。
  /// 任一门禁不通过立即抛 [ValidationFailure]，确保 **0 网络字节外发**。
  List<MultipartAttachmentPart> reassembleMultipartFiles({
    required List<RetainedExistingAttachment> existingAttachments,
    required List<PickedAttachmentDescriptor> newAttachments,
  }) {
    final ValidationFailure? err = validateCombinedDescriptors(
      existingAttachments: existingAttachments,
      newAttachments: newAttachments,
    );
    if (err != null) {
      throw err;
    }

    final List<MultipartAttachmentPart> parts = <MultipartAttachmentPart>[];
    for (final RetainedExistingAttachment retained in existingAttachments) {
      if (retained.markedForRemoval) {
        continue;
      }
      final Uint8List bytes = retained.vo.tryDecodeBytes()!;
      final String fileName = retained.vo.originalName.trim();
      final String ext = _constraints.extractLowerExtension(fileName);
      final String mime = _resolveCanonicalMime(
        extension: ext,
        explicitMime: retained.vo.contentType,
      );
      parts.add(
        MultipartAttachmentPart(
          fileName: fileName,
          bytes: bytes,
          mimeType: mime,
        ),
      );
    }

    for (final PickedAttachmentDescriptor picked in newAttachments) {
      final String fileName = picked.fileName.trim();
      final String ext = _constraints.extractLowerExtension(fileName);
      final String mime = _resolveCanonicalMime(
        extension: ext,
        explicitMime: picked.mimeType,
      );
      parts.add(
        MultipartAttachmentPart(
          fileName: fileName,
          bytes: picked.bytes,
          mimeType: mime,
        ),
      );
    }
    return List<MultipartAttachmentPart>.unmodifiable(parts);
  }

  ValidationFailure? _validateSingleEntry({
    required String fileName,
    required int sizeBytes,
    String? rawMimeType,
    bool isExistingServerAttachment = false,
  }) {
    final String trimmed = fileName.trim();
    if (trimmed.isEmpty ||
        trimmed.length > AttachmentConstraints.maxFileNameLength ||
        trimmed.runes.length > AttachmentConstraints.maxFileNameLength) {
      return ValidationFailure(
        '附件文件名长度须在 1~${AttachmentConstraints.maxFileNameLength} 字符之间（当前 ${trimmed.runes.length} 字符）',
      );
    }

    final String ext = _constraints.extractLowerExtension(trimmed);
    if (!isExistingServerAttachment &&
        !AttachmentConstraints.allowedReceiptExtensions.contains(ext)) {
      return ValidationFailure(
        '不支持的附件格式「${ext.isEmpty ? trimmed : ".$ext"}」',
      );
    }

    if (!isExistingServerAttachment &&
        rawMimeType != null &&
        rawMimeType.trim().isNotEmpty) {
      final String cleanMime =
          rawMimeType.trim().toLowerCase().split(';').first.trim();
      if (!MultipartAttachmentReassembler.isExplicitMimeCompatibleWithExtension(
        extension: ext,
        cleanMime: cleanMime,
      )) {
        return ValidationFailure(
          '附件「$trimmed」的文件格式不受支持，已跳过上传',
        );
      }
    }

    if (sizeBytes <= 0 ||
        sizeBytes > AttachmentConstraints.maxSingleAttachmentBytes) {
      return ValidationFailure(
        '单个附件大小不能超过 5MB：「$trimmed」当前为 $sizeBytes bytes',
      );
    }
    return null;
  }

  static String _resolveCanonicalMime({
    required String extension,
    String? explicitMime,
  }) {
    final String cleanExplicit =
        (explicitMime ?? '').trim().toLowerCase().split(';').first.trim();
    if (cleanExplicit.isNotEmpty &&
        cleanExplicit != 'application/octet-stream' &&
        _allowedExplicitMimes.contains(cleanExplicit)) {
      return cleanExplicit;
    }
    return _canonicalMimeByExtension[extension] ?? 'application/octet-stream';
  }
}

/// 多分类拆分单行草稿槽（携带 `isAmountTouched` 脏位以无损保护编辑态未触碰的历史 4 位小数金额如 `12.3456`）。
@immutable
class QuickAddSplitRowDraft extends Equatable {
  const QuickAddSplitRowDraft({
    required this.rowId,
    this.categoryId,
    this.categoryName = '',
    this.rawExpression = '',
    this.originalHistoricalAmount,
    this.isAmountTouched = true,
  });

  final String rowId;
  final int? categoryId;
  final String categoryName;
  final String rawExpression;
  final DecimalMoney? originalHistoricalAmount;

  /// 编辑态载入历史分录时初始化为 `false`；仅当用户主动修改本行金额/算式后翻转为 `true`。
  final bool isAmountTouched;

  /// 解析当前行有效十进制金额：未触碰历史槽位直接原样返回 `originalHistoricalAmount`（不经 `toFixed(2)` 截断！）。
  DecimalMoney? tryEvaluateMoney(ExpressionAstEvaluator evaluator) {
    if (!isAmountTouched && originalHistoricalAmount != null) {
      return originalHistoricalAmount;
    }
    final ExpressionEvalResult res = evaluator.evaluate(rawExpression);
    if (!res.isSuccess || res.isEmptyExpression) {
      return null;
    }
    return res.roundedMoney;
  }

  QuickAddSplitRowDraft copyWith({
    int? categoryId,
    bool clearCategoryId = false,
    String? categoryName,
    String? rawExpression,
    DecimalMoney? originalHistoricalAmount,
    bool clearOriginalHistoricalAmount = false,
    bool? isAmountTouched,
  }) {
    return QuickAddSplitRowDraft(
      rowId: rowId,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      categoryName: categoryName ?? this.categoryName,
      rawExpression: rawExpression ?? this.rawExpression,
      originalHistoricalAmount: clearOriginalHistoricalAmount
          ? null
          : (originalHistoricalAmount ?? this.originalHistoricalAmount),
      isAmountTouched: isAmountTouched ?? this.isAmountTouched,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        rowId,
        categoryId,
        categoryName,
        rawExpression,
        originalHistoricalAmount,
        isAmountTouched,
      ];
}

/// 附加费用（`extraType = 1 手续费` | `2 优惠`）单行草稿槽。
@immutable
class QuickAddExtraItemDraft extends Equatable {
  const QuickAddExtraItemDraft({
    required this.extraType,
    required this.rawExpression,
    this.extraId,
    this.accountSide = 1,
    this.categoryId,
    this.remark = '',
    this.originalHistoricalAmount,
    this.isAmountTouched = true,
  });

  final int? extraId;

  /// `1` 手续费 / `2` 优惠。
  final int extraType;
  final String rawExpression;

  /// `1` 转出/主账户侧 (`from`) / `2` 转入目标账户侧 (`to`)。
  final int accountSide;
  final int? categoryId;
  final String remark;
  final DecimalMoney? originalHistoricalAmount;
  final bool isAmountTouched;

  bool get isFee => extraType == 1;
  bool get isDiscount => extraType == 2;

  DecimalMoney? tryEvaluateMoney(ExpressionAstEvaluator evaluator) {
    if (!isAmountTouched && originalHistoricalAmount != null) {
      return originalHistoricalAmount;
    }
    final ExpressionEvalResult res = evaluator.evaluate(rawExpression);
    if (!res.isSuccess || res.isEmptyExpression) {
      return null;
    }
    return res.roundedMoney;
  }

  QuickAddExtraItemDraft copyWith({
    int? extraType,
    String? rawExpression,
    int? accountSide,
    int? categoryId,
    bool clearCategoryId = false,
    String? remark,
    DecimalMoney? originalHistoricalAmount,
    bool clearOriginalHistoricalAmount = false,
    bool? isAmountTouched,
  }) {
    return QuickAddExtraItemDraft(
      extraId: extraId,
      extraType: extraType ?? this.extraType,
      rawExpression: rawExpression ?? this.rawExpression,
      accountSide: accountSide ?? this.accountSide,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      remark: remark ?? this.remark,
      originalHistoricalAmount: clearOriginalHistoricalAmount
          ? null
          : (originalHistoricalAmount ?? this.originalHistoricalAmount),
      isAmountTouched: isAmountTouched ?? this.isAmountTouched,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        extraId,
        extraType,
        rawExpression,
        accountSide,
        categoryId,
        remark,
        originalHistoricalAmount,
        isAmountTouched,
      ];
}

/// 资金账户槽位可用性与撤权/停用/移入回收站原位绯红锁定评估结果（严格对齐《卷 A-02 §5.1》零静默替换契约）。
@immutable
class AccountSlotDiagnostic extends Equatable {
  const AccountSlotDiagnostic({
    required this.boundAccountId,
    required this.boundAccountName,
    required this.currencyCode,
    required this.isRevokedOrInvalidLocked,
    this.crimsonWarningMessage,
  });

  static const AccountSlotDiagnostic unbound = AccountSlotDiagnostic(
    boundAccountId: null,
    boundAccountName: '',
    currencyCode: '',
    isRevokedOrInvalidLocked: false,
  );

  final int? boundAccountId;
  final String boundAccountName;
  final String currencyCode;

  /// 为 `true` 时：UI 必须在原位保留原账户胶囊并以 58 色绯红卡警示，同时硬置灰禁用提交键（绝不静默替换成 `eligibleAccounts.first` 或清空为 `null`！）。
  final bool isRevokedOrInvalidLocked;
  final String? crimsonWarningMessage;

  @override
  List<Object?> get props => <Object?>[
        boundAccountId,
        boundAccountName,
        currencyCode,
        isRevokedOrInvalidLocked,
        crimsonWarningMessage,
      ];
}

/// 账户资格过滤与撤权原位诊断纯函数守卫。
@immutable
final class QuickAddAccountGuard {
  const QuickAddAccountGuard();

  bool get isEnabled => true;
  /// 筛选当前 `billType` 与槽位方向允许正常选用的启用账户列表。
  static List<EnabledAccountOptionDto> filterEligibleAccounts({
    required GroupQuickAddAccountsSnapshot snapshot,
    required int billType,
    bool isTransferTarget = false,
    FinanceOrderQuickAddContextDto? orderContext,
    OrderActionCapability? orderAction,
  }) {
    if (orderAction != null && orderAction.forbidsAccountSelection) {
      return const <EnabledAccountOptionDto>[];
    }
    final String? requiredOrderCurr = orderContext?.currencyCode
        .trim()
        .toUpperCase();
    return snapshot.enabledAccounts
        .where((EnabledAccountOptionDto acc) {
          if (!acc.supportsQuickAddDirection(
            billType,
            isTransferTarget: isTransferTarget,
          )) {
            return false;
          }
          if (requiredOrderCurr != null &&
              requiredOrderCurr.isNotEmpty &&
              acc.currencyCode.trim().toUpperCase() != requiredOrderCurr) {
            return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  /// 对当前绑定的 `accountId`（或转账 `toAccountId`）执行零静默替换原位诊断。
  static AccountSlotDiagnostic diagnoseBoundAccount({
    required int? boundAccountId,
    required String fallbackAccountName,
    required String fallbackCurrencyCode,
    required GroupQuickAddAccountsSnapshot snapshot,
    required bool accountsLoaded,
    required int billType,
    bool isTransferTarget = false,
    FinanceOrderQuickAddContextDto? orderContext,
    OrderActionCapability? orderAction,
  }) {
    if (boundAccountId == null || boundAccountId <= 0) {
      return AccountSlotDiagnostic.unbound;
    }
    if (orderAction != null && orderAction.forbidsAccountSelection) {
      final String label = fallbackAccountName.trim().isNotEmpty
          ? fallbackAccountName.trim()
          : '#$boundAccountId';
      return AccountSlotDiagnostic(
        boundAccountId: boundAccountId,
        boundAccountName: label,
        currencyCode: fallbackCurrencyCode,
        isRevokedOrInvalidLocked: true,
        crimsonWarningMessage:
            '! 核销动作无现金流，禁止关联资金账户「$label」',
      );
    }

    final EnabledAccountOptionDto? known =
        snapshot.allKnownAccountsById[boundAccountId];
    final String resolvedName = (known?.accountName.trim().isNotEmpty ?? false)
        ? known!.accountName.trim()
        : (fallbackAccountName.trim().isNotEmpty
              ? fallbackAccountName.trim()
              : '账户 #$boundAccountId');
    final String resolvedCurr = (known?.currencyCode.trim().isNotEmpty ?? false)
        ? known!.currencyCode.trim().toUpperCase()
        : fallbackCurrencyCode.trim().toUpperCase();
    final String permLabel = EnabledAccountOptionDto.requiredPermissionLabelZh(
      billType,
      isTransferTarget: isTransferTarget,
    );

    if (known == null) {
      if (!accountsLoaded) {
        return AccountSlotDiagnostic(
          boundAccountId: boundAccountId,
          boundAccountName: resolvedName,
          currencyCode: resolvedCurr,
          isRevokedOrInvalidLocked: false,
        );
      }
      return AccountSlotDiagnostic(
        boundAccountId: boundAccountId,
        boundAccountName: resolvedName,
        currencyCode: resolvedCurr,
        isRevokedOrInvalidLocked: true,
        crimsonWarningMessage:
            '! 原选账户「$resolvedName」已停用、移入回收站或已无「$permLabel」权限，请手动改选其他账户',
      );
    }

    if (known.recycleBin) {
      return AccountSlotDiagnostic(
        boundAccountId: boundAccountId,
        boundAccountName: resolvedName,
        currencyCode: resolvedCurr,
        isRevokedOrInvalidLocked: true,
        crimsonWarningMessage:
            '! 原选账户「$resolvedName」已移入账户回收站，请先恢复或手动改选其他账户',
      );
    }
    if (!known.enable) {
      return AccountSlotDiagnostic(
        boundAccountId: boundAccountId,
        boundAccountName: resolvedName,
        currencyCode: resolvedCurr,
        isRevokedOrInvalidLocked: true,
        crimsonWarningMessage:
            '! 原选账户「$resolvedName」已被停用，请先启用或手动改选其他账户',
      );
    }
    if (!known.supportsQuickAddDirection(
      billType,
      isTransferTarget: isTransferTarget,
    )) {
      return AccountSlotDiagnostic(
        boundAccountId: boundAccountId,
        boundAccountName: resolvedName,
        currencyCode: resolvedCurr,
        isRevokedOrInvalidLocked: true,
        crimsonWarningMessage:
            '! 原选账户「$resolvedName」已关闭「$permLabel」权限，请手动改选其他账户',
      );
    }

    if (orderContext != null) {
      final String orderCurr = orderContext.currencyCode.trim().toUpperCase();
      if (orderCurr.isNotEmpty && resolvedCurr != orderCurr) {
        return AccountSlotDiagnostic(
          boundAccountId: boundAccountId,
          boundAccountName: resolvedName,
          currencyCode: resolvedCurr,
          isRevokedOrInvalidLocked: true,
          crimsonWarningMessage:
              '! 原选账户「$resolvedName」($resolvedCurr) 与单据币种 ($orderCurr) 不一致',
        );
      }
    }

    return AccountSlotDiagnostic(
      boundAccountId: boundAccountId,
      boundAccountName: resolvedName,
      currencyCode: resolvedCurr,
      isRevokedOrInvalidLocked: false,
    );
  }
}

/// 四模式实时 `toFixed(2)` 含费等式与外币双行无截断折算计算快照（对齐《卷 A-02 §5.1》）。
@immutable
class QuickAddEquationSummary extends Equatable {
  const QuickAddEquationSummary({
    required this.billType,
    required this.accountCurrency,
    required this.bookBaseCurrency,
    required this.grossAmount,
    required this.discountTotal,
    required this.feeTotal,
    required this.primaryAccountNetSettlement,
    required this.transferTargetNetSettlement,
    required this.isCrossCurrencyAccount,
    required this.isCrossCurrencyTransfer,
    this.fxReferenceRateToBook,
    this.estimatedBookBaseNetAmount,
  });

  final int billType;
  final String accountCurrency;
  final String bookBaseCurrency;
  final DecimalMoney grossAmount;
  final DecimalMoney discountTotal;
  final DecimalMoney feeTotal;

  /// 主账户实际结算净额（支出侧 `gross + fee - discount`；转出侧 `gross + fromFee - fromDiscount`；收入/收益 `gross`）。
  final DecimalMoney primaryAccountNetSettlement;

  /// 转账目标账户实际入账净额（仅 `billType == 3` 非空：`targetGross - toFee + toDiscount`）。
  final DecimalMoney? transferTargetNetSettlement;

  final bool isCrossCurrencyAccount;
  final bool isCrossCurrencyTransfer;
  final Decimal? fxReferenceRateToBook;
  final DecimalMoney? estimatedBookBaseNetAmount;

  /// 构造全脱敏兼容的实时 `toFixed(2)` 完整等式文案（传入 `AmountPrivacyMasker` 确保 `hideAmounts == true` 时 0 原值泄漏）。
  String formatEquationLine(
    AmountPrivacyMasker masker, {
    String? transferTargetCurrency,
    String languageCode = 'zh',
  }) {
    final bool isEn = languageCode.toLowerCase().startsWith('en');
    final String origSym = currencySymbolForIso(accountCurrency);
    switch (billType) {
      case 1:
      case 7:
      case 9:
      case 12:
        final String grossFmt = _formatFixed2WithMasker(
          masker,
          grossAmount,
          symbol: origSym,
        );
        final String discFmt = _formatFixed2WithMasker(
          masker,
          discountTotal,
          symbol: origSym,
        );
        final String feeFmt = _formatFixed2WithMasker(
          masker,
          feeTotal,
          symbol: origSym,
        );
        final bool isRefund = primaryAccountNetSettlement.isNegative;
        final DecimalMoney displaySigned = isRefund
            ? primaryAccountNetSettlement.abs()
            : -primaryAccountNetSettlement.abs();
        final String netFmt = _formatFixed2WithMasker(
          masker,
          displaySigned,
          symbol: origSym,
          forcePlusSign: isRefund,
        );
        if (isEn) {
          final String netLabelEn = isRefund ? 'Refund' : 'Net';
          return 'Gross $grossFmt $kUnicodeTrueMinus Discount $discFmt + Fee $feeFmt = $netLabelEn $netFmt';
        }
        final String netLabel = isRefund ? '退款入账' : '实扣';
        return '原价 $grossFmt $kUnicodeTrueMinus 优惠 $discFmt + 手续费 $feeFmt = $netLabel $netFmt';

      case 3:
        final String toCurr =
            (transferTargetCurrency ?? accountCurrency).trim().toUpperCase();
        final String toSym = currencySymbolForIso(toCurr);
        final String outFmt = _formatFixed2WithMasker(
          masker,
          -primaryAccountNetSettlement,
          symbol: origSym,
        );
        final String inFmt = _formatFixed2WithMasker(
          masker,
          transferTargetNetSettlement ?? grossAmount,
          symbol: toSym,
          forcePlusSign: (transferTargetNetSettlement ?? grossAmount).isPositive,
        );
        if (!feeTotal.isZero || !discountTotal.isZero) {
          final String feeFmt = _formatFixed2WithMasker(
            masker,
            feeTotal,
            symbol: origSym,
          );
          if (isEn) {
            return 'Out $outFmt (incl. fee $feeFmt) → In $inFmt';
          }
          return '转出扣减 $outFmt (含费 $feeFmt) → 转入到账 $inFmt';
        }
        if (isEn) {
          return 'Out $outFmt → In $inFmt';
        }
        return '转出扣减 $outFmt → 转入到账 $inFmt';

      case 2:
      case 5:
      case 8:
      case 10:
      case 11:
      default:
        final bool isReversal = grossAmount.isNegative;
        final String grossFmt = _formatFixed2WithMasker(
          masker,
          grossAmount,
          symbol: origSym,
          forcePlusSign: !isReversal && !grossAmount.isZero,
        );
        if (isEn) {
          final String targetLabelEn = isReversal ? 'Reversal Out' : 'Net In';
          return 'Total $grossFmt = $targetLabelEn $grossFmt';
        }
        final String targetLabel = isReversal ? '冲减出账' : '账户实际入账';
        return '分类合计 $grossFmt = $targetLabel $grossFmt';
    }
  }

  /// 外币账户第 1 行：原币种符号 + 数值 + ISO 代码（例如 `−$42.00 USD`，隐藏态 `$ •••• USD`）。
  String formatForeignPrimaryLine(AmountPrivacyMasker masker) {
    final String iso = accountCurrency.trim().toUpperCase();
    final String sym = currencySymbolForIso(iso);
    final bool isOutflow =
        billType == 1 || billType == 3 || billType == 7 || billType == 9 || billType == 12;
    final DecimalMoney signedNet = isOutflow
        ? -primaryAccountNetSettlement
        : primaryAccountNetSettlement;
    final String valText = _formatFixed2WithMasker(
      masker,
      signedNet,
      symbol: sym,
      forcePlusSign: signedNet.isPositive,
    );
    return '$valText $iso';
  }

  /// 外币账户第 2 行无截断折算文案（例如 `折合账本本位币 ≈ ¥304.29 CNY · 参考汇率 7.2450`，隐藏态全掩码 `••••`）。
  String formatForeignSecondaryLine(
    AmountPrivacyMasker masker, {
    String languageCode = 'zh',
  }) {
    final bool isEn = languageCode.toLowerCase().startsWith('en');
    final String baseIso = bookBaseCurrency.trim().toUpperCase();
    final String baseSym = currencySymbolForIso(baseIso);
    if (fxReferenceRateToBook == null || estimatedBookBaseNetAmount == null) {
      return isEn
          ? 'Book Base ($baseIso) · Live reference rate pending'
          : '折合账本本位币（$baseIso）· 实时参考汇率待获取';
    }
    final String bookAmtFmt = _formatFixed2WithMasker(
      masker,
      estimatedBookBaseNetAmount!.abs(),
      symbol: baseSym,
    );
    final String rateFmt = masker.hideAmounts
        ? AmountPrivacyMasker.maskedToken
        : DecimalMoney(fxReferenceRateToBook!)
              .roundHalfUp(scale: 4)
              .value
              .toStringAsFixed(4);
    if (isEn) {
      return 'Book Base ≈ $bookAmtFmt $baseIso · Ref. Rate $rateFmt';
    }
    return '折合账本本位币 ≈ $bookAmtFmt $baseIso · 参考汇率 $rateFmt';
  }

  static String currencySymbolForIso(String rawIso) {
    return switch (rawIso.trim().toUpperCase()) {
      'CNY' || 'RMB' => '¥',
      'USD' => r'$',
      'EUR' => '€',
      'GBP' => '£',
      'HKD' => r'HK$',
      'TWD' => r'NT$',
      'SGD' => r'S$',
      'JPY' => '¥',
      final String other => other,
    };
  }

  static String _formatFixed2WithMasker(
    AmountPrivacyMasker masker,
    DecimalMoney money, {
    required String symbol,
    bool forcePlusSign = false,
  }) {
    final bool spaceAfter = symbol.length > 1 && !symbol.endsWith(r'$');
    if (masker.hideAmounts) {
      return spaceAfter
          ? '$symbol ${AmountPrivacyMasker.maskedToken}'
          : '$symbol${AmountPrivacyMasker.maskedToken}';
    }
    final DecimalMoney fixed2 = money.roundHalfUp();
    final String prefix = spaceAfter ? '$symbol ' : symbol;
    return fixed2.formatDisplay(
      currencySymbol: prefix,
      forcePlusSign: forcePlusSign,
      maxFractionDigits: 2,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        billType,
        accountCurrency,
        bookBaseCurrency,
        grossAmount,
        discountTotal,
        feeTotal,
        primaryAccountNetSettlement,
        transferTargetNetSettlement,
        isCrossCurrencyAccount,
        isCrossCurrencyTransfer,
        fxReferenceRateToBook,
        estimatedBookBaseNetAmount,
      ];
}

/// 经过全矩阵前置校验后可直接发送 Multipart `@RequestPart("data")` 的冻结命令包。
@immutable
class ValidatedQuickAddSubmission extends Equatable {
  const ValidatedQuickAddSubmission({
    required this.isOrderV2Pipeline,
    required this.isModifyExisting,
    required this.bookId,
    required this.billType,
    required this.title,
    required this.grossAmount,
    required this.primaryNetSettlement,
    required this.currencyCode,
    required this.confirm,
    required this.include,
    required this.tradeTime,
    required this.requestId,
    required this.dataJson,
    required this.multipartFiles,
    this.existingBillId,
    this.orderId,
  });

  final bool isOrderV2Pipeline;
  final bool isModifyExisting;
  final int bookId;
  final int? existingBillId;
  final int? orderId;
  final int billType;
  final String title;
  final DecimalMoney grossAmount;
  final DecimalMoney primaryNetSettlement;
  final String currencyCode;
  final bool confirm;
  final bool include;
  final String tradeTime;
  final String requestId;
  final Map<String, Object?> dataJson;
  final List<MultipartAttachmentPart> multipartFiles;

  @override
  List<Object?> get props => <Object?>[
        isOrderV2Pipeline,
        isModifyExisting,
        bookId,
        existingBillId,
        orderId,
        billType,
        title,
        grossAmount,
        primaryNetSettlement,
        currencyCode,
        confirm,
        include,
        tradeTime,
        requestId,
        dataJson,
        multipartFiles,
      ];
}

/// 12 类 `BillTypeCapability` 全矩阵、历史 4 位小数无损保护、附件五重门禁与 4 集合 `<= 100` 上界前置构建器（对齐 `G-M3-02`）。
@immutable
class QuickAddCommandBuilder {
  const QuickAddCommandBuilder({
    this.evaluator = const ExpressionAstEvaluator(),
    this.attachmentValidator = const BillAttachmentValidator(),
    this.bounds = const BillContractBounds(),
  });

  final ExpressionAstEvaluator evaluator;
  final BillAttachmentValidator attachmentValidator;
  final BillContractBounds bounds;

  /// 前置校验启动意图（`create / edit / copy`）：
  /// - `4 ADJUST` 与 `6 LOSS` 新建/编辑/复制 100% 硬阻断（0 发包）；
  /// - `7..12` 无 `orderId`（历史孤立记录）新建/编辑/复制 100% 硬阻断（0 发包）；
  /// - 单据 V2 分录「复制同款」严格核对 `sourceActionCode` 是否仍在最新 `allowedEntryActions` 白名单内，
  ///   若已移除则 100% 硬阻断（**严禁回退 `allowedEntryActions.first`！**）。
  static ValidationFailure? validateLaunchIntent({
    required QuickAddLaunchKind kind,
    required int billType,
    FortuneBillDto? sourceBill,
    FinanceOrderQuickAddContextDto? orderContext,
    String? sourceActionCode,
  }) {
    final BillTypeCapability? cap = BillTypeCapability.registry[billType];
    if (cap == null) {
      return ValidationFailure('不支持的流水类型编码 ($billType)');
    }

    if (billType == 4) {
      return const ValidationFailure(
        '余额调整记录由账户「余额校准」自动生成，不支持直接新建、编辑或复制',
      );
    }
    if (billType == 6) {
      return const ValidationFailure(
        '历史理财亏损记录仅支持查看或删除，不支持直接编辑或复制',
      );
    }

    final int? effectiveOrderId = orderContext?.orderId ?? sourceBill?.orderId;
    final bool isOrderPipeline =
        cap.requiresOrderV2ForEditOrCopy || effectiveOrderId != null;

    if (!isOrderPipeline) {
      if (kind == QuickAddLaunchKind.createNew && !cap.allowPublicCreate) {
        return ValidationFailure('${cap.labelZh} 不支持在普通记账台直接新建');
      }
      if (kind == QuickAddLaunchKind.editExisting && !cap.allowRegularEdit) {
        return ValidationFailure('${cap.labelZh} 不支持编辑修改');
      }
      if (kind == QuickAddLaunchKind.copySameStyle && !cap.allowRegularCopy) {
        return ValidationFailure('${cap.labelZh} 不支持复制同款');
      }
      return null;
    }

    // 单据 V2 分录管线（7..12 或携带 orderId 的单据利息/费用/核销分录）
    if (effectiveOrderId == null || effectiveOrderId <= 0) {
      return ValidationFailure(
        '该笔历史「${cap.labelZh}」未关联报销或借贷单据，已设为只读保护',
      );
    }
    if (orderContext == null) {
      return ValidationFailure(
        '${cap.labelZh} 缺少关联父单据 #$effectiveOrderId 最新上下文快照，已拦截操作',
      );
    }
    if (kind == QuickAddLaunchKind.editExisting &&
        sourceBill != null &&
        sourceBill.isLegacyOrderLedgerV0) {
      return const ValidationFailure(
        '旧版历史单据明细仅供核对查阅，不支持直接编辑',
      );
    }
    if (orderContext.isReadOnlyLocked) {
      return ValidationFailure(
        '关联单据 #${orderContext.orderId} 当前处于归档或待核对只读状态，暂不可新增或修改明细',
      );
    }

    if (kind == QuickAddLaunchKind.copySameStyle) {
      final String cleanAction = (sourceActionCode ?? '').trim();
      final OrderActionCapability? matched =
          OrderActionCapability.resolveCopyTargetStrict(
        orderType: orderContext.orderType,
        sourceActionCode: cleanAction,
        latestAllowedEntryActions: orderContext.allowedEntryActions,
        reconciliationStatus: orderContext.reconciliationStatus,
        pendingAmount: orderContext.pendingAmount,
      );
      if (matched == null) {
        return ValidationFailure(
          '单据动作「${cleanAction.isEmpty ? cap.enumCode : cleanAction}」当前不在最新允许动作白名单 (${orderContext.allowedEntryActions.join(",")}) 内，禁止复制或回退其他动作',
        );
      }
    } else if (kind == QuickAddLaunchKind.createNew) {
      final String cleanAction = (sourceActionCode ?? '').trim();
      final List<OrderActionCapability> activeActions =
          OrderActionCapability.enrichAllowedActions(
        orderType: orderContext.orderType,
        allowedEntryActions: orderContext.allowedEntryActions,
        reconciliationStatus: orderContext.reconciliationStatus,
        pendingAmount: orderContext.pendingAmount,
      );
      final bool allowed = activeActions.any(
        (OrderActionCapability a) => a.actionCode == cleanAction,
      );
      if (!allowed) {
        return ValidationFailure(
          '单据动作「$cleanAction」当前不可执行，已前置阻断',
        );
      }
    }

    return null;
  }

  /// 执行全量前置契约校验并构造最终 Multipart `data` JSON 与 `files` 二进制分片（任一违例抛 [ValidationFailure]，0 发包）。
  ValidatedQuickAddSubmission buildValidatedSubmission({
    required QuickAddSessionMode sessionMode,
    required int bookId,
    required String bookBaseCurrency,
    required int billType,
    required bool isMultiSplitMode,
    required String mainAmountExpression,
    required DecimalMoney? untouchedMainHistoricalAmount,
    required bool isMainAmountTouched,
    required int? selectedPrimaryCategoryId,
    required String selectedPrimaryCategoryName,
    required CategoryTypeEnum? selectedPrimaryCategoryType,
    required List<QuickAddSplitRowDraft> splitRows,
    required Map<int, CategoryTypeEnum> knownCategoryTypesById,
    required int? accountId,
    required AccountSlotDiagnostic primaryAccountDiag,
    required int? toAccountId,
    required AccountSlotDiagnostic transferTargetAccountDiag,
    required String? transferConvertedAmountExpression,
    required DecimalMoney? untouchedTransferConvertedAmount,
    required bool isTransferConvertedAmountTouched,
    required bool didChangeTransferMoneyOrAccountOnEdit,
    required int? payeeId,
    required List<int> tagIdList,
    required List<int> memberIdList,
    required List<QuickAddExtraItemDraft> extras,
    required String? customTitle,
    required bool hasExplicitCustomTitle,
    required String remark,
    required String tradeTime,
    required bool confirm,
    required bool include,
    required List<RetainedExistingAttachment> existingAttachments,
    required List<PickedAttachmentDescriptor> newAttachments,
    int? existingBillId,
    FinanceOrderQuickAddContextDto? orderContext,
    OrderActionCapability? orderAction,
    String? requestIdOverride,
  }) {
    if (bookId <= 0) {
      throw const ValidationFailure('请先选择有效的当前账本');
    }

    final QuickAddLaunchKind effectiveKind = switch (sessionMode) {
      QuickAddSessionMode.editExisting => QuickAddLaunchKind.editExisting,
      QuickAddSessionMode.copyPrefilledClean ||
      QuickAddSessionMode.copyPrefilledDirty =>
        QuickAddLaunchKind.copySameStyle,
      QuickAddSessionMode.cleanCreate => QuickAddLaunchKind.createNew,
    };

    // 1. 12 类 BillTypeCapability 与单据 V2 管线准入硬门禁
    final ValidationFailure? launchErr = validateLaunchIntent(
      kind: effectiveKind,
      billType: billType,
      orderContext: orderContext,
      sourceActionCode: orderAction?.actionCode,
    );
    if (launchErr != null) {
      throw launchErr;
    }

    final BillTypeCapability cap = BillTypeCapability.of(billType);
    final bool isModify = sessionMode == QuickAddSessionMode.editExisting;
    if (isModify && (existingBillId == null || existingBillId <= 0)) {
      throw const ValidationFailure('未找到要编辑的账单记录');
    }

    final bool isOrderV2 =
        cap.requiresOrderV2ForEditOrCopy || orderContext != null;
    if (isOrderV2 && orderContext == null) {
      throw ValidationFailure('${cap.labelZh} 需关联对应的报销或借贷单据入账');
    }

    final bool isWriteOff =
        orderAction?.orderComponent == OrderComponentKind.writeOff;

    // 2. 文本长度与核销必填备注门禁
    final String trimmedRemark = remark.trim();
    if (trimmedRemark.runes.length > kMaxBillRemarkLength) {
      throw ValidationFailure(
        '备注长度不能超过 $kMaxBillRemarkLength 个字符（当前 ${trimmedRemark.runes.length}）',
      );
    }
    if (isWriteOff && trimmedRemark.isEmpty) {
      throw const ValidationFailure('差额核销 / 债务豁免必须填写核销原因备注');
    }

    late final String resolvedTitle;
    if (hasExplicitCustomTitle) {
      resolvedTitle = (customTitle ?? '').trim();
      if (resolvedTitle.isEmpty) {
        throw const ValidationFailure('账单标题不能为空或纯空白字符');
      }
    } else {
      final String candidate = (customTitle ?? '').trim();
      if (candidate.isNotEmpty) {
        resolvedTitle = candidate;
      } else if (billType == 3) {
        resolvedTitle = '内部转账';
      } else if (isMultiSplitMode &&
          splitRows.isNotEmpty &&
          splitRows.first.categoryName.trim().isNotEmpty) {
        resolvedTitle = splitRows.first.categoryName.trim();
      } else if (selectedPrimaryCategoryName.trim().isNotEmpty) {
        resolvedTitle = selectedPrimaryCategoryName.trim();
      } else {
        resolvedTitle = orderAction?.labelZh ?? cap.labelZh;
      }
    }
    if (resolvedTitle.runes.length > BillContractBounds.maxTitleLength) {
      throw ValidationFailure(
        '账单标题长度不能超过 ${BillContractBounds.maxTitleLength} 个字符（当前 ${resolvedTitle.runes.length}）',
      );
    }

    final String cleanTradeTime = tradeTime.trim();
    if (!ServerClockFormatter.isValidTradeTime(cleanTradeTime)) {
      throw ValidationFailure(
        '记账时间请按 年-月-日 时:分:秒 格式填写（当前：$tradeTime）',
      );
    }

    // 3. 4 类提交集合 <= 100 前置上界硬门禁（0 网络包拦截！）
    final ValidationFailure? tagBoundErr = bounds.validateSubmitCollectionSize(
      tagIdList,
      fieldName: 'tagIdList',
    );
    if (tagBoundErr != null) {
      throw tagBoundErr;
    }
    final ValidationFailure? memberBoundErr =
        bounds.validateSubmitCollectionSize(
      memberIdList,
      fieldName: 'memberIdList',
    );
    if (memberBoundErr != null) {
      throw memberBoundErr;
    }
    final ValidationFailure? extrasBoundErr =
        bounds.validateSubmitCollectionSize(
      extras,
      fieldName: 'extras',
    );
    if (extrasBoundErr != null) {
      throw extrasBoundErr;
    }

    // 4. 资金账户与撤权原位绯红硬锁门禁
    if (primaryAccountDiag.isRevokedOrInvalidLocked) {
      throw ValidationFailure(
        primaryAccountDiag.crimsonWarningMessage ?? '原选账户权限已变更，请手动改选有效账户',
      );
    }
    if (isWriteOff) {
      if (accountId != null) {
        throw const ValidationFailure('差额核销与债务豁免不产生实际收付款，无需选择资金账户');
      }
    } else {
      if (accountId == null || accountId <= 0) {
        throw ValidationFailure('请选择有效的${billType == 3 ? "转出" : ""}资金账户');
      }
    }

    if (billType == 3) {
      if (transferTargetAccountDiag.isRevokedOrInvalidLocked) {
        throw ValidationFailure(
          transferTargetAccountDiag.crimsonWarningMessage ??
              '原选转入账户权限已变更，请手动改选有效转入账户',
        );
      }
      if (toAccountId == null || toAccountId <= 0) {
        throw const ValidationFailure('内部转账必须选择有效的转入目标账户');
      }
      if (accountId == toAccountId) {
        throw const ValidationFailure('内部转账的转出账户与转入账户不能相同');
      }
    } else if (cap.forbidsToAccount && toAccountId != null) {
      throw ValidationFailure('${cap.labelZh} 无需选择转入目标账户');
    }

    final String primaryCurrency = primaryAccountDiag.currencyCode.isNotEmpty
        ? primaryAccountDiag.currencyCode
        : (orderContext?.currencyCode ?? bookBaseCurrency);
    final String primarySymbol =
        QuickAddEquationSummary.currencySymbolForIso(primaryCurrency);
    final String targetCurrency =
        transferTargetAccountDiag.currencyCode.isNotEmpty
            ? transferTargetAccountDiag.currencyCode
            : primaryCurrency;
    final bool isCrossCurrencyTransfer = billType == 3 &&
        primaryCurrency.toUpperCase() != targetCurrency.toUpperCase();

    // 5. 分类金额对 categoryAmountPair 与主金额解析（含未触碰历史 4 位小数无损保护！）
    final List<Map<String, Object?>> serializedCategoryPairs =
        <Map<String, Object?>>[];
    late final DecimalMoney grossTotal;
    late final String serializedGrossWire;

    if (cap.requiresEmptyCategoryPair) {
      // billType == 3 TRANSFER: categoryAmountPair 必须严格序列化为空数组 `[]`（绝不为 null 或非空）！
      grossTotal = _resolveSlotMoneyOrThrow(
        rawExpression: mainAmountExpression,
        untouchedHistorical: isModify ? untouchedMainHistoricalAmount : null,
        isTouched: !isModify || isMainAmountTouched,
        capability: cap,
        isOrderV2: isOrderV2,
        currencySymbol: primarySymbol,
      );
      serializedGrossWire = (!isModify ||
              isMainAmountTouched ||
              untouchedMainHistoricalAmount == null)
          ? grossTotal.toWireFixed2()
          : grossTotal.toWirePreservingHistoricalScale();
    } else {
      final CategoryTypeEnum expectedCatType =
          cap.categoryTreeDomain == CategoryTreeDomain.income
              ? CategoryTypeEnum.income
              : CategoryTypeEnum.expense;

      if (isMultiSplitMode) {
        if (splitRows.isEmpty) {
          throw ValidationFailure('${cap.labelZh} 至少需要保留 1 行分类金额明细');
        }
        final ValidationFailure? splitBoundErr =
            bounds.validateSubmitCollectionSize(
          splitRows,
          fieldName: 'categoryAmountPair',
        );
        if (splitBoundErr != null) {
          throw splitBoundErr;
        }
        DecimalMoney sum = DecimalMoney.zero;
        bool anyUntouched4Dec = false;
        for (int i = 0; i < splitRows.length; i++) {
          final QuickAddSplitRowDraft row = splitRows[i];
          if (row.categoryId == null || row.categoryId! <= 0) {
            throw ValidationFailure('第 ${i + 1} 行拆分明细尚未选择有效分类');
          }
          final CategoryTypeEnum? actualType =
              knownCategoryTypesById[row.categoryId!];
          if (actualType != null && actualType != expectedCatType) {
            throw ValidationFailure(
              '第 ${i + 1} 行分类类型 (${actualType.labelZh}) 与 ${cap.labelZh} 不匹配（需使用${expectedCatType.labelZh}）',
            );
          }
          final bool rowTouched = !isModify ||
              row.isAmountTouched ||
              row.originalHistoricalAmount == null;
          final DecimalMoney rowMoney = _resolveSlotMoneyOrThrow(
            rawExpression: row.rawExpression,
            untouchedHistorical: isModify ? row.originalHistoricalAmount : null,
            isTouched: rowTouched,
            capability: cap,
            isOrderV2: isOrderV2,
            currencySymbol: primarySymbol,
          );
          if (!rowTouched && rowMoney.hasHistoricalHighPrecision) {
            anyUntouched4Dec = true;
          }
          sum = sum + rowMoney;
          serializedCategoryPairs.add(<String, Object?>{
            'categoryId': row.categoryId,
            'amount': rowTouched
                ? rowMoney.toWireFixed2()
                : rowMoney.toWirePreservingHistoricalScale(),
          });
        }
        _validateGrossBoundsAndZero(
          gross: sum,
          capability: cap,
          isOrderV2: isOrderV2,
          currencySymbol: primarySymbol,
        );
        grossTotal = sum;
        serializedGrossWire = anyUntouched4Dec
            ? sum.toWirePreservingHistoricalScale()
            : sum.toWireFixed2();
      } else {
        if (selectedPrimaryCategoryId == null ||
            selectedPrimaryCategoryId <= 0) {
          throw ValidationFailure('请为${cap.labelZh}选择一个有效${expectedCatType.labelZh}');
        }
        final CategoryTypeEnum? actualType = selectedPrimaryCategoryType ??
            knownCategoryTypesById[selectedPrimaryCategoryId];
        if (actualType != null && actualType != expectedCatType) {
          throw ValidationFailure(
            '所选分类类型 (${actualType.labelZh}) 与 ${cap.labelZh} 不匹配（需使用${expectedCatType.labelZh}）',
          );
        }
        final bool slotTouched = !isModify ||
            isMainAmountTouched ||
            untouchedMainHistoricalAmount == null;
        final DecimalMoney slotMoney = _resolveSlotMoneyOrThrow(
          rawExpression: mainAmountExpression,
          untouchedHistorical: isModify ? untouchedMainHistoricalAmount : null,
          isTouched: slotTouched,
          capability: cap,
          isOrderV2: isOrderV2,
          currencySymbol: primarySymbol,
        );
        grossTotal = slotMoney;
        serializedGrossWire = slotTouched
            ? slotMoney.toWireFixed2()
            : slotMoney.toWirePreservingHistoricalScale();
        serializedCategoryPairs.add(<String, Object?>{
          'categoryId': selectedPrimaryCategoryId,
          'amount': serializedGrossWire,
        });
      }
    }

    // 5B. 单据本金结清 / 差额核销超待结清余额前置硬拦截（!isModify 新建/复制时严禁超出 pendingAmount）
    if (!isModify &&
        isOrderV2 &&
        orderAction != null &&
        orderAction.lockedWhenPendingNonPositive &&
        orderContext?.pendingAmount != null &&
        grossTotal.compareTo(orderContext!.pendingAmount!) > 0) {
      throw ValidationFailure(
        '! 超出当前待结清余额 $primarySymbol${orderContext.pendingAmount!.toWireFixed2()}（结果无效）',
      );
    }

    // 6. 跨币种转账 convertedAmount 解析
    DecimalMoney? resolvedConvertedAmount;
    String? serializedConvertedWire;
    if (isCrossCurrencyTransfer) {
      final bool convTouched = !isModify ||
          isTransferConvertedAmountTouched ||
          untouchedTransferConvertedAmount == null;
      if (!convTouched) {
        resolvedConvertedAmount = untouchedTransferConvertedAmount;
        serializedConvertedWire = resolvedConvertedAmount
            .toWirePreservingHistoricalScale();
      } else if (transferConvertedAmountExpression != null &&
          transferConvertedAmountExpression.trim().isNotEmpty) {
        final ExpressionEvalResult convEval =
            evaluator.evaluate(transferConvertedAmountExpression);
        if (!convEval.isSuccess || convEval.roundedMoney == null) {
          throw ValidationFailure(
            '跨币种转入金额算式无效：${convEval.errorMessage ?? "请检查输入"}',
          );
        }
        if (convEval.roundedMoney!.isZero) {
          throw const ValidationFailure('跨币种转入目标金额不能为 0');
        }
        if ((grossTotal.isPositive && convEval.roundedMoney!.isNegative) ||
            (grossTotal.isNegative && convEval.roundedMoney!.isPositive)) {
          throw const ValidationFailure('跨币种转入金额正负方向必须与转出金额一致');
        }
        resolvedConvertedAmount = convEval.roundedMoney;
        serializedConvertedWire = resolvedConvertedAmount!.toWireFixed2();
      }
    }

    // 7. 附加费用 extras 校验（权限策略、必填 categoryId、跨币种转账锁定 accountSide=1、净额同号防印钞）
    if (extras.isNotEmpty) {
      if (isOrderV2 || cap.extrasPolicy == ExtrasSupportPolicy.forbidden) {
        throw ValidationFailure('${cap.labelZh} 不支持添加优惠或手续费');
      }
    }

    final List<Map<String, Object?>> serializedExtras =
        <Map<String, Object?>>[];
    DecimalMoney fromFeeSum = DecimalMoney.zero;
    DecimalMoney fromDiscountSum = DecimalMoney.zero;
    DecimalMoney toFeeSum = DecimalMoney.zero;
    DecimalMoney toDiscountSum = DecimalMoney.zero;

    for (int i = 0; i < extras.length; i++) {
      final QuickAddExtraItemDraft ex = extras[i];
      if (ex.extraType != 1 && ex.extraType != 2) {
        throw ValidationFailure('附加费用第 ${i + 1} 项类型非法 (${ex.extraType})');
      }
      final String cleanExtraRemark = ex.remark.trim();
      if (cleanExtraRemark.runes.length > kMaxBillExtraRemarkLength) {
        throw ValidationFailure(
          '附加费用备注长度不能超过 $kMaxBillExtraRemarkLength 字符（当前 ${cleanExtraRemark.runes.length}）',
        );
      }

      final bool exTouched =
          !isModify || ex.isAmountTouched || ex.originalHistoricalAmount == null;
      final DecimalMoney? exMoney = ex.tryEvaluateMoney(evaluator);
      if (exMoney == null || !exMoney.isPositive) {
        throw ValidationFailure(
          '${ex.isDiscount ? "优惠" : "手续费"}金额必须严格大于 ${primarySymbol}0.00',
        );
      }
      if (exMoney.abs().value > kMaxQuickAddAbsAmount) {
        throw ValidationFailure(
          '${ex.isDiscount ? "优惠" : "手续费"}金额超出单笔上限',
        );
      }

      final int effectiveSide = ex.accountSide;
      int? effectiveExtraCatId = ex.categoryId;

      if (cap.extrasPolicy == ExtrasSupportPolicy.expenseWithRequiredCategory) {
        // 普通支出 EXPENSE(1)：每项 extra 必须绑定有效支出分类 categoryId != null，且锁定 accountSide = 1！
        if (effectiveExtraCatId == null || effectiveExtraCatId <= 0) {
          throw ValidationFailure(
            '请为${ex.isDiscount ? "优惠" : "手续费"}选择一个支出分类',
          );
        }
        if (effectiveSide != 1) {
          throw const ValidationFailure('普通支出的附加费用固定由付款账户承担');
        }
      } else if (cap.extrasPolicy ==
          ExtrasSupportPolicy
              .transferSameCurrencyDualOrCrossCurrencyOutNullCategory) {
        effectiveExtraCatId = null;
        if (effectiveSide != 1 && effectiveSide != 2) {
          throw const ValidationFailure('转账附加费必须指定转出方多扣 (1) 或转入方少收 (2)');
        }
        final bool enforceSide1ForCrossTransfer = isCrossCurrencyTransfer &&
            (!isModify || didChangeTransferMoneyOrAccountOnEdit);
        if (enforceSide1ForCrossTransfer && effectiveSide != 1) {
          throw const ValidationFailure(
            '跨币种转账的手续费固定从转出账户扣除',
          );
        }
      }

      if (effectiveSide == 2) {
        if (ex.isFee) {
          toFeeSum = toFeeSum + exMoney;
        } else {
          toDiscountSum = toDiscountSum + exMoney;
        }
      } else {
        if (ex.isFee) {
          fromFeeSum = fromFeeSum + exMoney;
        } else {
          fromDiscountSum = fromDiscountSum + exMoney;
        }
      }

      serializedExtras.add(<String, Object?>{
        'billId': ?existingBillId,
        'extraType': ex.extraType,
        'amount': exTouched
            ? exMoney.toWireFixed2()
            : exMoney.toWirePreservingHistoricalScale(),
        'accountSide': effectiveSide,
        'categoryId': effectiveExtraCatId,
        if (cleanExtraRemark.isNotEmpty) 'remark': cleanExtraRemark,
      });
    }

    // 8. 实付/实转净额同号门禁（严格对齐服务端 FortuneBillExtraCategoryValidator.validateNetAmount，防止优惠 >= 原价+手续费导致净额归零或翻转印钞！）
    final DecimalMoney primaryNet =
        grossTotal + fromFeeSum - fromDiscountSum;
    if (billType == 1 && extras.isNotEmpty) {
      if (grossTotal.isPositive && !primaryNet.isPositive) {
        final String discFmt =
            '$primarySymbol${fromDiscountSum.toWireFixed2()}';
        final String ceilingFmt =
            '$primarySymbol${(grossTotal + fromFeeSum).toWireFixed2()}';
        throw ValidationFailure(
          '优惠金额 $discFmt 不能大于或等于原价与手续费合计 $ceilingFmt（实扣净额须大于 ${primarySymbol}0.00）',
        );
      }
      if (grossTotal.isNegative && !primaryNet.isNegative) {
        throw ValidationFailure(
          '消费退款附加费用调整后净额必须仍小于 ${primarySymbol}0.00',
        );
      }
    } else if (billType == 3 && extras.isNotEmpty) {
      final DecimalMoney effectiveTargetGross =
          resolvedConvertedAmount ?? grossTotal;
      final DecimalMoney targetNet =
          effectiveTargetGross - toFeeSum + toDiscountSum;
      final String toSym =
          QuickAddEquationSummary.currencySymbolForIso(targetCurrency);
      if (grossTotal.isPositive) {
        if (!primaryNet.isPositive) {
          throw ValidationFailure(
            '转出侧优惠金额 $primarySymbol${fromDiscountSum.toWireFixed2()} 不能大于或等于转出金额与手续费合计 $primarySymbol${(grossTotal + fromFeeSum).toWireFixed2()}',
          );
        }
        if (!targetNet.isPositive) {
          throw ValidationFailure(
            '转入侧手续费 $toSym${toFeeSum.toWireFixed2()} 不能大于或等于转入金额 $toSym${(effectiveTargetGross + toDiscountSum).toWireFixed2()}',
          );
        }
      } else if (grossTotal.isNegative) {
        if (!primaryNet.isNegative || !targetNet.isNegative) {
          throw const ValidationFailure('冲正转账附加费用调整后双侧净额必须仍小于 0');
        }
      }
    }

    // 9. 票据附件五重门禁校验 + 保留旧附件 Base64 二进制合并重装（违例立即抛 ValidationFailure，0 发包）
    final List<MultipartAttachmentPart> assembledFiles =
        attachmentValidator.reassembleMultipartFiles(
      existingAttachments: existingAttachments,
      newAttachments: newAttachments,
    );

    // 10. 构造幂等键 requestId 与 1:1 对齐服务端 Java Command 的 JSON 字典
    final String requestId = (requestIdOverride != null &&
            requestIdOverride.trim().isNotEmpty)
        ? requestIdOverride.trim()
        : UuidV4Generator.generate();
    if (requestId.length > BillContractBounds.maxRequestIdLength) {
      throw const ValidationFailure(
        '提交识别码长度超出限制',
      );
    }

    final bool effectiveConfirm = isWriteOff || confirm;
    final List<int> dedupTagIds = _dedupPositiveIds(tagIdList);
    final List<int> dedupMemberIds = _dedupPositiveIds(memberIdList);

    final Map<String, Object?> payload = <String, Object?>{
      if (isModify) 'billId': existingBillId,
      'bookId': bookId,
      'title': resolvedTitle,
      'tradeTime': cleanTradeTime,
      'accountId': isWriteOff ? null : accountId,
      if (isOrderV2) 'orderId': orderContext!.orderId,
      // 【工程约束 / 防误报】billType == 3 TRANSFER 强制输出空数组 `[]`，PROFIT == 5 严格输出整型 `5` 绝不降级为 `2`！
      'categoryAmountPair': serializedCategoryPairs,
      'amount': serializedGrossWire,
      'convertedAmount': ?serializedConvertedWire,
      'payeeId': billType == 3 ? null : payeeId,
      'billType': billType,
      'toAccountId': billType == 3 ? toAccountId : null,
      'confirm': effectiveConfirm,
      'include': include,
      'remark': trimmedRemark,
      'tagIdList': dedupTagIds,
      'memberIdList': dedupMemberIds,
      'extras': serializedExtras,
      if (orderAction != null)
        'orderComponent': orderAction.orderComponent.wireCode,
      'requestId': requestId,
      if (isOrderV2) 'expectedVersion': orderContext!.version,
    };

    return ValidatedQuickAddSubmission(
      isOrderV2Pipeline: isOrderV2,
      isModifyExisting: isModify,
      bookId: bookId,
      existingBillId: existingBillId,
      orderId: orderContext?.orderId,
      billType: billType,
      title: resolvedTitle,
      grossAmount: grossTotal,
      primaryNetSettlement: primaryNet,
      currencyCode: primaryCurrency,
      confirm: effectiveConfirm,
      include: include,
      tradeTime: cleanTradeTime,
      requestId: requestId,
      dataJson: Map<String, Object?>.unmodifiable(payload),
      multipartFiles: assembledFiles,
    );
  }

  DecimalMoney _resolveSlotMoneyOrThrow({
    required String rawExpression,
    required DecimalMoney? untouchedHistorical,
    required bool isTouched,
    required BillTypeCapability capability,
    required bool isOrderV2,
    required String currencySymbol,
  }) {
    late final DecimalMoney resolved;
    if (!isTouched && untouchedHistorical != null) {
      resolved = untouchedHistorical;
    } else {
      final ExpressionEvalResult eval = evaluator.evaluate(rawExpression);
      if (eval.isEmptyExpression) {
        throw ValidationFailure(
          '${capability.labelZh}金额不能为 ${currencySymbol}0.00，请输入非零有效金额',
        );
      }
      if (!eval.isSuccess || eval.roundedMoney == null) {
        if (eval.errorKind == ExpressionErrorKind.divisionByZero) {
          throw const ValidationFailure('算式中存在除以 0 错误，请检查输入');
        }
        throw ValidationFailure(
          '金额算式语法不完整或无效（${eval.errorMessage ?? rawExpression}）',
        );
      }
      resolved = eval.roundedMoney!;
    }

    _validateGrossBoundsAndZero(
      gross: resolved,
      capability: capability,
      isOrderV2: isOrderV2,
      currencySymbol: currencySymbol,
    );

    final ValidationFailure? capErr = capability.validateAmount(
      resolved,
      isAmountEdited: isTouched,
    );
    if (capErr != null) {
      throw capErr;
    }
    return resolved;
  }

  void _validateGrossBoundsAndZero({
    required DecimalMoney gross,
    required BillTypeCapability capability,
    required bool isOrderV2,
    required String currencySymbol,
  }) {
    if (gross.isZero) {
      throw ValidationFailure(
        '${capability.labelZh}金额不能为 ${currencySymbol}0.00，请输入非零有效金额',
      );
    }
    if (isOrderV2 && !gross.isPositive) {
      throw ValidationFailure(
        '${capability.labelZh}（单据分录）金额必须严格大于 ${currencySymbol}0.00',
      );
    }
    if (gross.abs().value > kMaxQuickAddAbsAmount) {
      throw ValidationFailure(
        '单笔金额超出系统上限 $currencySymbol${kMaxQuickAddAbsAmount.toStringAsFixed(2)}',
      );
    }
  }

  static List<int> _dedupPositiveIds(List<int> rawIds) {
    final List<int> out = <int>[];
    final Set<int> seen = <int>{};
    for (final int id in rawIds) {
      if (id > 0 && seen.add(id)) {
        out.add(id);
      }
    }
    return out;
  }
}

/// 极速记账台写回执值对象。
@immutable
class QuickAddCommitOutcome extends Equatable {
  const QuickAddCommitOutcome({
    required this.billId,
    required this.bookId,
    required this.billType,
    required this.title,
    required this.displayAmount,
    required this.currencyCode,
    required this.isConfirmed,
    required this.tradeTime,
    required this.requestId,
    this.orderId,
    this.updatedOrderVersion,
    this.idempotentReplayed = false,
    this.billLifecycle = BillLifecycleHeader.active,
  });

  final int billId;
  final int bookId;
  final int? orderId;
  final int billType;
  final String title;
  final DecimalMoney displayAmount;
  final String currencyCode;
  final bool isConfirmed;
  final String tradeTime;
  final String requestId;
  final int? updatedOrderVersion;
  final bool idempotentReplayed;
  final BillLifecycleHeader billLifecycle;

  @override
  List<Object?> get props => <Object?>[
        billId,
        bookId,
        orderId,
        billType,
        title,
        displayAmount,
        currencyCode,
        isConfirmed,
        tradeTime,
        requestId,
        updatedOrderVersion,
        idempotentReplayed,
        billLifecycle,
      ];
}

/// `L2` `quick_add` 网络读写服务（封装 `POST /fortune/bill/add`、`PUT /fortune/bill/modify`、`GET /fortune/bill/file/{billId}/getByBillId`，单据 V2 委托 `L3` `OrderV2QuickAddPort`）。
class QuickAddApiService {
  QuickAddApiService({
    required FortuneApiClient? Function() apiClientProvider,
    OrderV2QuickAddPort? orderV2Port,
  })  : _apiClientProvider = apiClientProvider,
        _orderV2Port = orderV2Port ??
            DefaultHttpOrderV2QuickAddAdapter(
              apiClientProvider: apiClientProvider,
            );

  final FortuneApiClient? Function() _apiClientProvider;
  final OrderV2QuickAddPort _orderV2Port;

  bool get hasActiveClient => _apiClientProvider() != null;

  TrustedServerClockTracker? get activeClockTracker =>
      _apiClientProvider()?.clockTracker;

  OrderV2QuickAddPort get orderV2Port => _orderV2Port;

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      throw const UnauthenticatedSessionException('当前尚未连接服务器，请先完成登录连接');
    }
    return client;
  }

  /// 编辑态按需加载存量票据附件（`GET /fortune/bill/file/{billId}/getByBillId`）。
  Future<List<FortuneFileVo>> fetchExistingBillAttachments({
    required int billId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/bill/file/$billId/getByBillId',
    );
    if (resp.code != FortuneBizCodes.success) {
      throw FortuneBusinessException(
        bizCode: resp.code,
        message: resp.message.trim().isNotEmpty
            ? resp.message.trim()
            : '读取账单票据附件失败',
      );
    }
    final Object? raw = resp.data;
    if (raw is! Iterable) {
      return const <FortuneFileVo>[];
    }
    final List<FortuneFileVo> files = <FortuneFileVo>[];
    for (final Object? item in raw) {
      if (item is Map) {
        files.add(
          FortuneFileVo.fromJson(
            item.map(
              (Object? k, Object? v) =>
                  MapEntry<String, Object?>(k.toString(), v),
            ),
          ),
        );
      }
    }
    return List<FortuneFileVo>.unmodifiable(files);
  }

  /// 执行已通过前置校验的普通管线或单据 V2 分录管线提交（双写 `data.requestId` 与 `X-Client-Request-Id` 请求头）。
  Future<QuickAddCommitOutcome> executeValidatedSubmission(
    ValidatedQuickAddSubmission submission, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);

    if (submission.isOrderV2Pipeline) {
      final int orderId = submission.orderId!;
      if (submission.isModifyExisting) {
        final int targetBillId = submission.existingBillId!;
        final FinanceOrderMutationResultDto res =
            await _orderV2Port.modifyOrderEntry(
          bookId: submission.bookId,
          orderId: orderId,
          billId: targetBillId,
          dataJson: submission.dataJson,
          files: submission.multipartFiles,
          requestId: submission.requestId,
          authorizer: authorizer,
          targetGroupRole: targetGroupRole,
        );
        return QuickAddCommitOutcome(
          billId: res.billId ?? targetBillId,
          bookId: submission.bookId,
          orderId: orderId,
          billType: submission.billType,
          title: submission.title,
          displayAmount: submission.primaryNetSettlement,
          currencyCode: submission.currencyCode,
          isConfirmed: submission.confirm,
          tradeTime: submission.tradeTime,
          requestId: submission.requestId,
          updatedOrderVersion: res.version,
          idempotentReplayed: res.replayed,
        );
      } else {
        final FinanceOrderMutationResultDto res =
            await _orderV2Port.createOrderEntry(
          bookId: submission.bookId,
          orderId: orderId,
          dataJson: submission.dataJson,
          files: submission.multipartFiles,
          requestId: submission.requestId,
          authorizer: authorizer,
          targetGroupRole: targetGroupRole,
        );
        return QuickAddCommitOutcome(
          billId: res.billId ?? 0,
          bookId: submission.bookId,
          orderId: orderId,
          billType: submission.billType,
          title: submission.title,
          displayAmount: submission.primaryNetSettlement,
          currencyCode: submission.currencyCode,
          isConfirmed: submission.confirm,
          tradeTime: submission.tradeTime,
          requestId: submission.requestId,
          updatedOrderVersion: res.version,
          idempotentReplayed: res.replayed,
        );
      }
    }

    // 普通流水管线（1 EXPENSE / 2 INCOME / 3 TRANSFER / 5 PROFIT）
    if (submission.isModifyExisting) {
      final int targetBillId = submission.existingBillId!;
      final FortuneApiResponse<Object?> resp =
          await _requireClient().putMultipartDataAndFiles(
        '/fortune/bill/modify',
        dataJson: submission.dataJson,
        files: submission.multipartFiles,
        clientRequestId: submission.requestId,
      );
      if (resp.code != FortuneBizCodes.success) {
        throw FortuneBusinessException(
          bizCode: resp.code,
          message: resp.message.trim().isNotEmpty
              ? resp.message.trim()
              : '修改账单流水失败',
        );
      }
      return QuickAddCommitOutcome(
        billId: targetBillId,
        bookId: submission.bookId,
        billType: submission.billType,
        title: submission.title,
        displayAmount: submission.primaryNetSettlement,
        currencyCode: submission.currencyCode,
        isConfirmed: submission.confirm,
        tradeTime: submission.tradeTime,
        requestId: submission.requestId,
        idempotentReplayed: resp.idempotentReplayed,
      );
    } else {
      final FortuneApiResponse<Object?> resp =
          await _requireClient().postMultipartDataAndFiles(
        '/fortune/bill/add',
        dataJson: submission.dataJson,
        files: submission.multipartFiles,
        clientRequestId: submission.requestId,
      );
      if (resp.code != FortuneBizCodes.success) {
        throw FortuneBusinessException(
          bizCode: resp.code,
          message: resp.message.trim().isNotEmpty
              ? resp.message.trim()
              : '新增账单流水失败',
        );
      }
      final int createdBillId = _extractBillId(resp.data) ?? 0;
      return QuickAddCommitOutcome(
        billId: createdBillId,
        bookId: submission.bookId,
        billType: submission.billType,
        title: submission.title,
        displayAmount: submission.primaryNetSettlement,
        currencyCode: submission.currencyCode,
        isConfirmed: submission.confirm,
        tradeTime: submission.tradeTime,
        requestId: submission.requestId,
        idempotentReplayed: resp.idempotentReplayed,
      );
    }
  }

  /// 执行底层写操作或原 `requestId` 幂等重放，并经 [PendingWireOutcomeClassifier] 输出精确五分流结果（绝不将 `HTTP 200 + code=500 / 坏 JSON` 误判为成功清锁！）。
  Future<PendingWireAttemptResult> attemptRawSubmissionWire({
    required PendingPipelineKind pipeline,
    required PendingActionType actionType,
    required int bookId,
    required Map<String, Object?> dataJson,
    required List<MultipartAttachmentPart> files,
    required String requestId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int? existingBillId,
    int? orderId,
  }) async {
    try {
      authorizer.requireBookActor(targetGroupRole: targetGroupRole);
      if (pipeline == PendingPipelineKind.orderV2Entry) {
        final int targetOrderId = orderId ?? 0;
        if (actionType == PendingActionType.modify) {
          final int targetBillId = existingBillId ?? 0;
          final FinanceOrderMutationResultDto res =
              await _orderV2Port.modifyOrderEntry(
            bookId: bookId,
            orderId: targetOrderId,
            billId: targetBillId,
            dataJson: dataJson,
            files: files,
            requestId: requestId,
            authorizer: authorizer,
            targetGroupRole: targetGroupRole,
          );
          return PendingWireAttemptResult(
            kind: PendingWireOutcomeKind.lockClearedDone,
            billId: res.billId ?? targetBillId,
            updatedOrderVersion: res.version,
            idempotentReplayed: res.replayed,
          );
        } else {
          final FinanceOrderMutationResultDto res =
              await _orderV2Port.createOrderEntry(
            bookId: bookId,
            orderId: targetOrderId,
            dataJson: dataJson,
            files: files,
            requestId: requestId,
            authorizer: authorizer,
            targetGroupRole: targetGroupRole,
          );
          final int resolvedBillId = res.billId ?? 0;
          if (resolvedBillId <= 0) {
            return const PendingWireAttemptResult(
              kind: PendingWireOutcomeKind.replayDeferredRetry,
              errorMessage: '未能确认新明细编号，已保留待核对记录以免重复记账',
            );
          }
          return PendingWireAttemptResult(
            kind: PendingWireOutcomeKind.lockClearedDone,
            billId: resolvedBillId,
            updatedOrderVersion: res.version,
            idempotentReplayed: res.replayed,
          );
        }
      }

      // 普通流水管线（POST /fortune/bill/add | PUT /fortune/bill/modify）
      final FortuneApiResponse<Object?> resp =
          actionType == PendingActionType.modify
              ? await _requireClient().putMultipartDataAndFiles(
                  '/fortune/bill/modify',
                  dataJson: dataJson,
                  files: files,
                  clientRequestId: requestId,
                )
              : await _requireClient().postMultipartDataAndFiles(
                  '/fortune/bill/add',
                  dataJson: dataJson,
                  files: files,
                  clientRequestId: requestId,
                );
      return PendingWireOutcomeClassifier.classifyNormalBillResponse(
        resp: resp,
        actionType: actionType,
        existingBillId: existingBillId,
      );
    } on Object catch (e) {
      return PendingWireOutcomeClassifier.classifyThrownException(e);
    }
  }

  /// 重连恢复前发起轻量受认证只读探针同步真实服务端 `HTTP Date` 授时与节点三阶基线版本（`1.8.2` vs `< 1.8.2`）。
  Future<ServerNodeBaselineInfo?> probeBaselineAndSyncTrustedClock() async {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      return null;
    }
    String apiVersion = '';
    bool? registerEnabled;
    bool? passwordRsaSupported;
    try {
      final FortuneApiResponse<Object?> verResp =
          await client.getJson('/getApiVersion');
      if (verResp.isValidJsonEnvelope &&
          verResp.code == FortuneBizCodes.success &&
          verResp.data != null) {
        apiVersion = verResp.data.toString().trim();
      }
    } on Object {
      // 允许单测或局部降级继续尝试 /getConfig
    }
    try {
      final FortuneApiResponse<Object?> cfgResp =
          await client.getJson('/getConfig');
      if (cfgResp.isValidJsonEnvelope &&
          cfgResp.code == FortuneBizCodes.success &&
          cfgResp.data is Map) {
        final Map<Object?, Object?> m = cfgResp.data! as Map<Object?, Object?>;
        final Object? reg = m['registerEnabled'] ?? m['isRegisterEnabled'];
        if (reg is bool) {
          registerEnabled = reg;
        }
        final Object? rsa = m['passwordRsaTransportSupported'];
        if (rsa is bool) {
          passwordRsaSupported = rsa;
        }
      }
    } on Object {
      // 忽略探针非致命异常
    }
    if (apiVersion.isEmpty &&
        registerEnabled == null &&
        passwordRsaSupported == null) {
      return null;
    }
    return ServerNodeBaselineInfo.fromProbe(
      apiVersion: apiVersion,
      registerEnabled: registerEnabled,
      passwordRsaTransportSupported: passwordRsaSupported,
    );
  }

  /// 定向拉取目标账本无筛选最新流水（同时更新受认证 `HTTP Date` 授时），供提交前基线快照与旧 `< 1.8.2` 节点唯一同指纹比对使用。
  Future<BillPageResultDto?> fetchRecentUnfilteredBills({
    required int bookId,
    required String baseCurrency,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int pageSize = 50,
  }) async {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null || bookId <= 0) {
      return null;
    }
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await client.getJson(
      '/fortune/bill/getPage',
      queryParameters: <String, Object?>{
        'bookId': bookId,
        'recycleBin': false,
        'pageNum': 1,
        'pageSize': pageSize,
        'orderColumn': BillSortColumn.tradeTime.wireName,
        'orderDirection': BillSortDirection.descending.wireName,
      },
    );
    if (!resp.isValidJsonEnvelope ||
        resp.code != FortuneBizCodes.success ||
        resp.data is! Map) {
      return null;
    }
    final Map<String, Object?> map = (resp.data! as Map<Object?, Object?>).map(
      (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
    );
    return BillPageResultDto.fromJson(
      map,
      fallbackCurrencyCode: baseCurrency,
    );
  }

  static int? _extractBillId(Object? rawData) {
    if (rawData is int) {
      return rawData;
    }
    if (rawData is num) {
      return rawData.toInt();
    }
    if (rawData is String) {
      return int.tryParse(rawData.trim());
    }
    if (rawData is Map) {
      final Object? nested = rawData['billId'] ?? rawData['id'];
      if (nested is int) {
        return nested;
      }
      if (nested is num) {
        return nested.toInt();
      }
      if (nested is String) {
        return int.tryParse(nested.trim());
      }
    }
    return null;
  }
}

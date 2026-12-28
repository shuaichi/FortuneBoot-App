import 'dart:convert';

import 'package:bloc/bloc.dart';
import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:meta/meta.dart';

/// 全介质金额、参考汇率、百分比、审计 JSON 与全币种动态 Toast 确定性脱敏器
/// （对齐《卷 A-02 §5.6》《卷 B-02 §6.5》《卷 C-01 §1.2.3》与门禁 `G-M1-05`）。
@immutable
class AmountPrivacyMasker extends Equatable {
  const AmountPrivacyMasker({required this.hideAmounts});

  static const String maskedToken = '••••';
  static const String maskedPercentageToken = '••%';
  static const String hiddenSemanticsZh = '金额已隐藏';
  static const String hiddenSemanticsEn = 'Amount hidden';

  static const String _isoPattern = 'CNY|USD|EUR|HKD|JPY|SGD|GBP|TWD';

  static final RegExp _fxEquationRegex = RegExp(
    r'\b1\s+(' +
        _isoPattern +
        r')\s*(?:=|兑|->|→)\s*[+\-\u2212]?\d[\d,]*(?:\.\d+)?\s+(' +
        _isoPattern +
        r')\b',
    caseSensitive: false,
  );

  static final RegExp _forwardReversePairRegex = RegExp(
    r'[+\-\u2212]?\d[\d,]*(?:\.\d+)?\s*\(\s*(反向|Inverse)\s*[+\-\u2212]?\d[\d,]*(?:\.\d+)?\s*\)',
    caseSensitive: false,
  );

  static final RegExp _labeledRateRegex = RegExp(
    r'(参考汇率|当前汇率|折算汇率|实时汇率|反向汇率|汇率|反向|Ref\.?\s*Rate|Exchange\s*Rate|Inverse\s*Rate|Inverse)\s*[:：=]?\s*[+\-\u2212]?\d[\d,]*(?:\.\d+)?(?:\s*[/／]\s*[+\-\u2212]?\d[\d,]*(?:\.\d+)?)?',
    caseSensitive: false,
  );

  static final RegExp _percentageRegex = RegExp(
    r'[+\-\u2212]?\d[\d,]*(?:\.\d+)?\s*%',
  );

  static final RegExp _prefixCurrencyAmountRegex = RegExp(
    r'(?:[+\-\u2212]\s*)?(HK\$|NT\$|S\$|\b(?:' +
        _isoPattern +
        r')\b|¥|￥|\$|€|£)\s*[+\-\u2212]?\d[\d,]*(?:\.\d+)?',
    caseSensitive: false,
  );

  static final RegExp _suffixIsoAmountRegex = RegExp(
    r'[+\-\u2212]?\d[\d,]*(?:\.\d+)?\s*\b(' + _isoPattern + r')\b',
    caseSensitive: false,
  );

  static const List<String> _sensitiveAuditKeyStems = <String>[
    'amount',
    'balance',
    'creditlimit',
    'limit',
    'apr',
    'interest',
    'rate',
    'price',
    'cost',
    'fee',
    'discount',
    'profit',
    'loss',
    'income',
    'expense',
    'principal',
    'networth',
    'valuation',
    'salvage',
    'quota',
    'threshold',
    'total',
  ];

  static const Set<String> _nonSensitiveExactAuditKeys = <String>{
    'id',
    'billid',
    'orderid',
    'bookid',
    'groupid',
    'accountid',
    'toaccountid',
    'userid',
    'categoryid',
    'payeeid',
    'memberid',
    'status',
    'type',
    'billtype',
    'version',
    'expectedversion',
    'currency',
    'currencycode',
    'defaultcurrency',
    'title',
    'remark',
    'tradetime',
    'createtime',
    'updatetime',
    'duedate',
    'canexpense',
    'canincome',
    'include',
    'confirm',
    'count',
    'totalcount',
    'entrycount',
    'pendingentrycount',
    'filecount',
    'usagecount',
    'unconfirmedcount',
  };

  final bool hideAmounts;

  String formatMoney(
    DecimalMoney money, {
    String currencyPrefix = '¥',
    bool forcePlusSign = false,
    bool spaceAfterPrefix = true,
  }) {
    final String cleanPrefix = currencyPrefix.trim();
    if (hideAmounts) {
      if (cleanPrefix.isEmpty) {
        return maskedToken;
      }
      return spaceAfterPrefix
          ? '$cleanPrefix $maskedToken'
          : '$cleanPrefix$maskedToken';
    }
    final String displayPrefix = cleanPrefix.isEmpty
        ? ''
        : (spaceAfterPrefix ? '$cleanPrefix ' : cleanPrefix);
    return money.formatDisplay(
      currencySymbol: displayPrefix,
      forcePlusSign: forcePlusSign,
    );
  }

  String formatUnsignedField(String rawTextOrAmount) {
    final String trimmed = rawTextOrAmount.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    if (hideAmounts) {
      return maskedToken;
    }
    return trimmed;
  }

  String formatSemanticsLabel({
    required String visibleLabel,
    bool english = false,
  }) {
    if (hideAmounts) {
      return english ? hiddenSemanticsEn : hiddenSemanticsZh;
    }
    return visibleLabel;
  }

  String formatReferenceRate({
    required String fromCurrency,
    required String toCurrency,
    required Decimal rate,
    bool labeled = false,
    bool english = false,
    int maxFractionDigits = 4,
  }) {
    final String from = fromCurrency.trim().toUpperCase();
    final String to = toCurrency.trim().toUpperCase();
    final String ratePrefix = english ? 'Ref. Rate' : '参考汇率';
    if (hideAmounts) {
      return labeled ? '$ratePrefix $maskedToken' : '1 $from = $maskedToken $to';
    }
    final String rateText = _formatRateDecimal(
      rate,
      maxFractionDigits: maxFractionDigits,
    );
    return labeled ? '$ratePrefix $rateText' : '1 $from = $rateText $to';
  }

  String formatForwardReverseRate({
    required Decimal forwardRate,
    required Decimal reverseRate,
    bool english = false,
    int maxFractionDigits = 4,
  }) {
    final String invWord = english ? 'Inverse' : '反向';
    if (hideAmounts) {
      return '$maskedToken ($invWord $maskedToken)';
    }
    final String fwd = _formatRateDecimal(
      forwardRate,
      maxFractionDigits: maxFractionDigits,
    );
    final String rev = _formatRateDecimal(
      reverseRate,
      maxFractionDigits: maxFractionDigits,
    );
    return '$fwd ($invWord $rev)';
  }

  String formatPercentage(
    Decimal percent, {
    bool signed = false,
    int fractionDigits = 2,
  }) {
    if (hideAmounts) {
      return maskedPercentageToken;
    }
    final DecimalMoney rounded =
        DecimalMoney(percent).roundHalfUp(scale: fractionDigits);
    final String numberText = rounded.formatDisplay(
      forcePlusSign: signed,
      minFractionDigits: fractionDigits,
      maxFractionDigits: fractionDigits,
      useGrouping: false,
    );
    return '$numberText%';
  }

  double neutralizeShareRatio(
    double ratio, {
    int itemCount = 1,
    bool equalShareWhenHidden = false,
  }) {
    if (!hideAmounts) {
      return ratio.clamp(0.0, 1.0);
    }
    if (equalShareWhenHidden && itemCount > 0) {
      return (1.0 / itemCount).clamp(0.0, 1.0);
    }
    return 0.0;
  }

  int neutralizeHeatmapIntensity(int bucket) => hideAmounts ? 0 : bucket;

  String maskToastMessage(String rawMessage) {
    if (!hideAmounts || rawMessage.isEmpty) {
      return rawMessage;
    }
    String result = rawMessage;

    result = result.replaceAllMapped(_fxEquationRegex, (Match m) {
      final String c1 = m.group(1)!.toUpperCase();
      final String c2 = m.group(2)!.toUpperCase();
      return '1 $c1 = $maskedToken $c2';
    });

    result = result.replaceAllMapped(_forwardReversePairRegex, (Match m) {
      final String word = m.group(1) ?? '反向';
      return '$maskedToken ($word $maskedToken)';
    });
    result = result.replaceAllMapped(_labeledRateRegex, (Match m) {
      return '${m.group(1)} $maskedToken';
    });

    result = result.replaceAll(_percentageRegex, maskedPercentageToken);

    result = result.replaceAllMapped(_prefixCurrencyAmountRegex, (Match m) {
      final String rawToken = m.group(1)!;
      final String token = _normalizeCurrencyTokenCase(rawToken);
      return '$token $maskedToken';
    });

    result = result.replaceAllMapped(_suffixIsoAmountRegex, (Match m) {
      final String iso = m.group(1)!.toUpperCase();
      return '$iso $maskedToken';
    });

    return result;
  }

  Object? maskAuditJson(Object? decodedJsonOrRawString) {
    if (!hideAmounts || decodedJsonOrRawString == null) {
      return decodedJsonOrRawString;
    }
    if (decodedJsonOrRawString is String) {
      final String trimmed = decodedJsonOrRawString.trim();
      if ((trimmed.startsWith('{') && trimmed.endsWith('}')) ||
          (trimmed.startsWith('[') && trimmed.endsWith(']'))) {
        try {
          final Object? decoded = jsonDecode(trimmed);
          final Object? maskedObj = _maskJsonNode(decoded);
          return jsonEncode(maskedObj);
        } on FormatException {
          return maskToastMessage(decodedJsonOrRawString);
        }
      }
      return maskToastMessage(decodedJsonOrRawString);
    }
    return _maskJsonNode(decodedJsonOrRawString);
  }

  Object? _maskJsonNode(Object? node) {
    if (node is Map<Object?, Object?>) {
      final Map<String, Object?> out = <String, Object?>{};
      for (final MapEntry<Object?, Object?> entry in node.entries) {
        final String key = entry.key.toString();
        final Object? val = entry.value;
        if (val == null) {
          out[key] = null;
        } else if (val is Map<Object?, Object?> || val is List<Object?>) {
          out[key] = _maskJsonNode(val);
        } else if (_isSensitiveAuditKey(key)) {
          out[key] = maskedToken;
        } else if (val is String) {
          out[key] = maskAuditJson(val);
        } else {
          out[key] = val;
        }
      }
      return out;
    }
    if (node is List<Object?>) {
      return node.map(_maskJsonNode).toList(growable: false);
    }
    return node;
  }

  static bool _isSensitiveAuditKey(String rawKey) {
    final String normalized = rawKey
        .trim()
        .toLowerCase()
        .replaceAll('_', '')
        .replaceAll('-', '');
    if (normalized.isEmpty ||
        _nonSensitiveExactAuditKeys.contains(normalized)) {
      return false;
    }
    // 【工程约束 / 防误报】注意 `'discount'` 与 `'account'` 虽以 `'count'` 结尾，但 `'discount'` 属敏感金额字段，不可被计数后缀排除！
    final bool isItemCounterSuffix = normalized.endsWith('count') &&
        !normalized.endsWith('discount') &&
        !normalized.endsWith('account');
    if (normalized.endsWith('id') ||
        isItemCounterSuffix ||
        normalized.endsWith('type') ||
        normalized.endsWith('status') ||
        normalized.endsWith('time') ||
        normalized.endsWith('date') ||
        normalized.endsWith('enabled') ||
        normalized.endsWith('flag')) {
      return false;
    }
    for (final String stem in _sensitiveAuditKeyStems) {
      if (normalized.contains(stem)) {
        return true;
      }
    }
    return false;
  }

  static String _normalizeCurrencyTokenCase(String rawToken) {
    if (rawToken == '￥') {
      return '¥';
    }
    return rawToken.toUpperCase();
  }

  static String _formatRateDecimal(
    Decimal rate, {
    required int maxFractionDigits,
  }) {
    final int targetScale = rate.scale.clamp(2, maxFractionDigits);
    return DecimalMoney(rate)
        .roundHalfUp(scale: targetScale)
        .value
        .toStringAsFixed(targetScale);
  }

  @override
  List<Object?> get props => <Object?>[hideAmounts];
}

@immutable
class AmountMaskState extends Equatable {
  const AmountMaskState({required this.hideAmounts});

  static const AmountMaskState visibleDefault =
      AmountMaskState(hideAmounts: false);
  static const AmountMaskState hidden = AmountMaskState(hideAmounts: true);

  final bool hideAmounts;

  AmountPrivacyMasker get masker =>
      AmountPrivacyMasker(hideAmounts: hideAmounts);

  @override
  List<Object?> get props => <Object?>[hideAmounts];
}

class AmountMaskCubit extends Cubit<AmountMaskState> {
  AmountMaskCubit({bool initialHideAmounts = false})
      : super(AmountMaskState(hideAmounts: initialHideAmounts));

  bool get hideAmounts => state.hideAmounts;

  AmountPrivacyMasker get masker => state.masker;

  void setHideAmounts(bool hide) {
    if (state.hideAmounts == hide) {
      return;
    }
    emit(AmountMaskState(hideAmounts: hide));
  }

  void toggleHideAmounts() => setHideAmounts(!state.hideAmounts);

  String formatMoney(
    DecimalMoney money, {
    String currencyPrefix = '¥',
    bool forcePlusSign = false,
    bool spaceAfterPrefix = true,
  }) {
    return state.masker.formatMoney(
      money,
      currencyPrefix: currencyPrefix,
      forcePlusSign: forcePlusSign,
      spaceAfterPrefix: spaceAfterPrefix,
    );
  }

  String formatUnsignedField(String rawTextOrAmount) =>
      state.masker.formatUnsignedField(rawTextOrAmount);

  String formatSemanticsLabel({
    required String visibleLabel,
    bool english = false,
  }) {
    return state.masker.formatSemanticsLabel(
      visibleLabel: visibleLabel,
      english: english,
    );
  }

  String formatReferenceRate({
    required String fromCurrency,
    required String toCurrency,
    required Decimal rate,
    bool labeled = false,
    bool english = false,
    int maxFractionDigits = 4,
  }) {
    return state.masker.formatReferenceRate(
      fromCurrency: fromCurrency,
      toCurrency: toCurrency,
      rate: rate,
      labeled: labeled,
      english: english,
      maxFractionDigits: maxFractionDigits,
    );
  }

  String formatForwardReverseRate({
    required Decimal forwardRate,
    required Decimal reverseRate,
    bool english = false,
    int maxFractionDigits = 4,
  }) {
    return state.masker.formatForwardReverseRate(
      forwardRate: forwardRate,
      reverseRate: reverseRate,
      english: english,
      maxFractionDigits: maxFractionDigits,
    );
  }

  String formatPercentage(
    Decimal percent, {
    bool signed = false,
    int fractionDigits = 2,
  }) {
    return state.masker.formatPercentage(
      percent,
      signed: signed,
      fractionDigits: fractionDigits,
    );
  }

  double neutralizeShareRatio(
    double ratio, {
    int itemCount = 1,
    bool equalShareWhenHidden = false,
  }) {
    return state.masker.neutralizeShareRatio(
      ratio,
      itemCount: itemCount,
      equalShareWhenHidden: equalShareWhenHidden,
    );
  }

  int neutralizeHeatmapIntensity(int bucket) =>
      state.masker.neutralizeHeatmapIntensity(bucket);

  String maskToastMessage(String rawMessage) =>
      state.masker.maskToastMessage(rawMessage);

  Object? maskAuditJson(Object? decodedJsonOrRawString) =>
      state.masker.maskAuditJson(decodedJsonOrRawString);
}

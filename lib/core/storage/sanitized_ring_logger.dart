import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/security/amount_mask_cubit.dart';
import 'package:meta/meta.dart';

/// 诊断日志级别枚举（`L4B` 纯无 UI 契约）。
enum DiagnosticLogLevel {
  debug('DEBUG'),
  info('INFO'),
  warning('WARN'),
  error('ERROR'),
  security('SECURITY');

  const DiagnosticLogLevel(this.wireCode);

  final String wireCode;
}

/// 单条已脱敏内存环形诊断日志记录（写入前已完成敏感凭据与私钥剥离，零明文凭据驻留）。
@immutable
class DiagnosticLogEntry extends Equatable {
  const DiagnosticLogEntry({
    required this.sequence,
    required this.timestampUtc,
    required this.level,
    required this.category,
    required this.sanitizedMessage,
    this.sanitizedContext = const <String, Object?>{},
  });

  final int sequence;
  final DateTime timestampUtc;
  final DiagnosticLogLevel level;
  final String category;
  final String sanitizedMessage;
  final Map<String, Object?> sanitizedContext;

  String formatLine({bool maskFinancialAmounts = false}) {
    const AmountPrivacyMasker amountMasker = AmountPrivacyMasker(
      hideAmounts: true,
    );
    final String msg = maskFinancialAmounts
        ? amountMasker.maskToastMessage(sanitizedMessage)
        : sanitizedMessage;
    if (sanitizedContext.isEmpty) {
      return '[${timestampUtc.toIso8601String()}] [#${sequence.toString().padLeft(4, '0')}] '
          '[${level.wireCode}] [$category] $msg';
    }
    final Object? ctxNode = maskFinancialAmounts
        ? amountMasker.maskAuditJson(sanitizedContext)
        : sanitizedContext;
    return '[${timestampUtc.toIso8601String()}] [#${sequence.toString().padLeft(4, '0')}] '
        '[${level.wireCode}] [$category] $msg | ${jsonEncode(ctxNode)}';
  }

  @override
  List<Object?> get props => <Object?>[
        sequence,
        timestampUtc,
        level,
        category,
        sanitizedMessage,
        sanitizedContext,
      ];
}

/// `L4B` 固定容量内存脱敏环形诊断日志器（对齐《卷 B-02 §6.3》500 条环形缓冲静态脱敏导出契约）。
///
/// 【工程约束 / 防误报】
/// 1. 所有日志在落入内存环形槽位**之前**强制执行多层敏感信息擦除：
///    - 剥离 `Authorization: Bearer <token>` 与一切三段式 JWT 为 `Bearer [REDACTED_JWT]` / `[REDACTED_JWT]`；
///    - 剥离 PEM 私钥块（`-----BEGIN ... KEY-----`）为 `[REDACTED_PEM_KEY]`；
///    - 递归掩码 JSON / Query / K-V / Context Map 中的 `password`、`oldPassword`、`newPassword`、
///      `token`、`cookie`、`set-cookie`、`verifier`、`salt`、`pin` 等凭据字段为 `[REDACTED]`；
///    - 将 `fortuneboot-pin://pair?fp=<64hex>` 及独立 64-hex 指纹压缩为只读尾 8 位视觉摘要 `[PIN_FP:...<TAIL8>]`；
/// 2. 当开启 `maskAmountsOnIngest` 或调用 `exportSanitizedLines(maskFinancialAmounts: true)` 时，
///    直接复用 `AmountPrivacyMasker` 遮蔽一切金额、汇率与财务百分比数值。
class SanitizedRingLogger {
  SanitizedRingLogger({
    this.capacity = defaultCapacity,
    this.maskAmountsOnIngest = false,
    DateTime Function()? utcClock,
  })  : assert(capacity > 0, 'capacity 必须大于 0'),
        _buffer = List<DiagnosticLogEntry?>.filled(capacity, null),
        _utcClock = utcClock ?? (() => DateTime.now().toUtc());

  static const int defaultCapacity = 500;
  static const String redactedJwtToken = '[REDACTED_JWT]';
  static const String redactedSecretToken = '[REDACTED]';
  static const String redactedPemToken = '[REDACTED_PEM_KEY]';

  static final Set<String> _sensitiveFieldNamesNormalized = <String>{
    'password',
    'oldpassword',
    'newpassword',
    'confirmpassword',
    'rawpassword',
    'token',
    'accesstoken',
    'refreshtoken',
    'jwt',
    'jwttoken',
    'usertoken',
    'authorization',
    'cookie',
    'setcookie',
    'verifier',
    'legacyverifier',
    'salt',
    'salthex',
    'pin',
    'newpin',
    'confirmpin',
    'pattern',
    'privatekey',
    'secret',
  };

  static final RegExp _pemKeyBlockRegex = RegExp(
    r'-----BEGIN [^-]*KEY-----[\s\S]*?-----END [^-]*KEY-----',
    caseSensitive: false,
  );

  static final RegExp _bearerTokenRegex = RegExp(
    r'\bBearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );

  static final RegExp _threeSegmentJwtRegex = RegExp(
    r'\beyJ[A-Za-z0-9_-]{4,}\.[A-Za-z0-9_-]{4,}\.[A-Za-z0-9_-]{4,}\b',
  );

  static final RegExp _genericJwtLikeRegex = RegExp(
    r'\b[A-Za-z0-9_-]{12,}\.[A-Za-z0-9_-]{12,}\.[A-Za-z0-9_-]{12,}\b',
  );

  static final RegExp _pinPairingUriRegex = RegExp(
    r'fortuneboot-pin://[^\s"<>]+',
    caseSensitive: false,
  );

  static final RegExp _colonSeparated64HexRegex = RegExp(
    r'\b(?:[0-9a-fA-F]{2}:){31}[0-9a-fA-F]{2}\b',
  );

  static final RegExp _bare64HexRegex = RegExp(
    r'\b[0-9a-fA-F]{64}\b',
  );

  static final RegExp _jsonSensitiveKvRegex = RegExp(
    r'"(password|oldPassword|newPassword|confirmPassword|token|jwt|jwtToken|userToken|cookie|set-cookie|Authorization|authorization|verifier|salt|pin|newPin|confirmPin)"\s*:\s*"([^"]*)"',
    caseSensitive: false,
  );

  static final RegExp _queryOrKvSensitiveRegex = RegExp(
    r'\b(password|oldPassword|newPassword|confirmPassword|token|jwt|jwtToken|cookie|set-cookie|authorization|verifier|salt|pin)=([^\s&",;]+)',
    caseSensitive: false,
  );

  static final RegExp _appLockVerifierInlineRegex = RegExp(
    r'\b(?:pin|pattern):[0-9a-fA-F]+:[0-9a-fA-F]+\b',
    caseSensitive: false,
  );

  final int capacity;
  bool maskAmountsOnIngest;
  final List<DiagnosticLogEntry?> _buffer;
  final DateTime Function() _utcClock;

  int _writeCursor = 0;
  int _count = 0;
  int _nextSequence = 1;

  int get length => _count;
  bool get isEmpty => _count == 0;

  void debug(
    String category,
    String message, {
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    record(
      level: DiagnosticLogLevel.debug,
      category: category,
      message: message,
      context: context,
    );
  }

  void info(
    String category,
    String message, {
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    record(
      level: DiagnosticLogLevel.info,
      category: category,
      message: message,
      context: context,
    );
  }

  void warning(
    String category,
    String message, {
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    record(
      level: DiagnosticLogLevel.warning,
      category: category,
      message: message,
      context: context,
    );
  }

  void error(
    String category,
    String message, {
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    record(
      level: DiagnosticLogLevel.error,
      category: category,
      message: message,
      context: context,
    );
  }

  void security(
    String category,
    String message, {
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    record(
      level: DiagnosticLogLevel.security,
      category: category,
      message: message,
      context: context,
    );
  }

  DiagnosticLogEntry record({
    required DiagnosticLogLevel level,
    required String category,
    required String message,
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    final String cleanMessage = sanitizeText(
      message,
      maskAmounts: maskAmountsOnIngest,
    );
    final Map<String, Object?> cleanContext = sanitizeContextMap(
      context,
      maskAmounts: maskAmountsOnIngest,
    );
    final DiagnosticLogEntry entry = DiagnosticLogEntry(
      sequence: _nextSequence++,
      timestampUtc: _utcClock(),
      level: level,
      category: category.trim().isEmpty ? 'general' : category.trim(),
      sanitizedMessage: cleanMessage,
      sanitizedContext: Map<String, Object?>.unmodifiable(cleanContext),
    );

    _buffer[_writeCursor] = entry;
    _writeCursor = (_writeCursor + 1) % capacity;
    if (_count < capacity) {
      _count += 1;
    }
    return entry;
  }

  /// 按时间先后（最旧 -> 最新）快照导出当前环形缓冲区中的全部日志项。
  List<DiagnosticLogEntry> snapshotEntries() {
    if (_count == 0) {
      return const <DiagnosticLogEntry>[];
    }
    final List<DiagnosticLogEntry> ordered = <DiagnosticLogEntry>[];
    final int start = _count < capacity ? 0 : _writeCursor;
    for (int i = 0; i < _count; i++) {
      final int idx = (start + i) % capacity;
      final DiagnosticLogEntry? item = _buffer[idx];
      if (item != null) {
        ordered.add(item);
      }
    }
    return List<DiagnosticLogEntry>.unmodifiable(ordered);
  }

  /// 导出供用户诊断复制/保存的脱敏文本行列表（默认同时启用财务金额脱敏）。
  List<String> exportSanitizedLines({bool maskFinancialAmounts = true}) {
    return snapshotEntries()
        .map(
          (DiagnosticLogEntry e) =>
              e.formatLine(maskFinancialAmounts: maskFinancialAmounts),
        )
        .toList(growable: false);
  }

  void clear() {
    for (int i = 0; i < _buffer.length; i++) {
      _buffer[i] = null;
    }
    _writeCursor = 0;
    _count = 0;
  }

  /// 对任意原始字符串执行幂等凭据与指纹脱敏。
  static String sanitizeText(
    String rawText, {
    bool maskAmounts = false,
  }) {
    if (rawText.isEmpty) {
      return rawText;
    }
    String text = rawText;

    // 1. 剥离任何私钥/公钥 PEM 文本块
    text = text.replaceAll(_pemKeyBlockRegex, redactedPemToken);

    // 2. 剥离 Authorization: Bearer <token> 与三段式 JWT
    text = text.replaceAll(_bearerTokenRegex, 'Bearer $redactedJwtToken');
    text = text.replaceAll(_threeSegmentJwtRegex, redactedJwtToken);
    text = text.replaceAll(_genericJwtLikeRegex, redactedJwtToken);

    // 3. 剥离应用锁 pin:<salt>:<digest> / pattern:<salt>:<digest>
    text = text.replaceAll(_appLockVerifierInlineRegex, redactedSecretToken);

    // 4. 掩码内联 JSON 与 Query/KV 敏感凭据字段
    text = text.replaceAllMapped(_jsonSensitiveKvRegex, (Match m) {
      return '"${m.group(1)}":"$redactedSecretToken"';
    });
    text = text.replaceAllMapped(_queryOrKvSensitiveRegex, (Match m) {
      return '${m.group(1)}=$redactedSecretToken';
    });

    // 5. 压缩配对二维码 URI 与 64-hex 指纹为只读尾 8 位视觉摘要
    text = text.replaceAllMapped(_pinPairingUriRegex, (Match m) {
      final String uriStr = m.group(0)!;
      final Uri? parsed = Uri.tryParse(uriStr);
      final String rawFp =
          (parsed?.queryParameters['fp'] ?? parsed?.queryParameters['sha256'] ?? '')
              .replaceAll(RegExp('[^0-9a-fA-F]'), '');
      if (rawFp.length >= 8) {
        final String tail8 =
            rawFp.substring(rawFp.length - 8).toUpperCase();
        return 'fortuneboot-pin://pair?fp=[PIN_FP:...$tail8]';
      }
      return 'fortuneboot-pin://pair?fp=[PIN_FP:REDACTED]';
    });
    text = text.replaceAllMapped(_colonSeparated64HexRegex, (Match m) {
      final String hex = m.group(0)!.replaceAll(':', '').toUpperCase();
      final String tail8 = hex.substring(hex.length - 8);
      return '[PIN_FP:...$tail8]';
    });
    text = text.replaceAllMapped(_bare64HexRegex, (Match m) {
      final String hex = m.group(0)!.toUpperCase();
      final String tail8 = hex.substring(hex.length - 8);
      return '[PIN_FP:...$tail8]';
    });

    if (maskAmounts) {
      const AmountPrivacyMasker masker = AmountPrivacyMasker(hideAmounts: true);
      text = masker.maskToastMessage(text);
    }
    return text;
  }

  /// 递归脱敏结构化上下文字典。
  static Map<String, Object?> sanitizeContextMap(
    Map<String, Object?> rawMap, {
    bool maskAmounts = false,
  }) {
    if (rawMap.isEmpty) {
      return const <String, Object?>{};
    }
    final Map<String, Object?> out = <String, Object?>{};
    for (final MapEntry<String, Object?> entry in rawMap.entries) {
      final String key = entry.key;
      out[key] = _sanitizeNode(
        keyHint: key,
        value: entry.value,
        maskAmounts: maskAmounts,
      );
    }
    return out;
  }

  static Object? _sanitizeNode({
    required String? keyHint,
    required Object? value,
    required bool maskAmounts,
  }) {
    if (keyHint != null && _isSensitiveKeyName(keyHint)) {
      return redactedSecretToken;
    }
    if (value == null) {
      return null;
    }
    if (value is String) {
      return sanitizeText(value, maskAmounts: maskAmounts);
    }
    if (value is num || value is bool) {
      if (maskAmounts && keyHint != null) {
        const AmountPrivacyMasker masker =
            AmountPrivacyMasker(hideAmounts: true);
        final Object? maskedMap =
            masker.maskAuditJson(<String, Object?>{keyHint: value});
        if (maskedMap is Map && maskedMap[keyHint] == AmountPrivacyMasker.maskedToken) {
          return AmountPrivacyMasker.maskedToken;
        }
      }
      return value;
    }
    if (value is Map) {
      final Map<String, Object?> nested = <String, Object?>{};
      for (final MapEntry<Object?, Object?> e in value.entries) {
        final String k = e.key.toString();
        nested[k] = _sanitizeNode(
          keyHint: k,
          value: e.value,
          maskAmounts: maskAmounts,
        );
      }
      return nested;
    }
    if (value is Iterable) {
      return value
          .map(
            (Object? item) => _sanitizeNode(
              keyHint: null,
              value: item,
              maskAmounts: maskAmounts,
            ),
          )
          .toList(growable: false);
    }
    return sanitizeText(value.toString(), maskAmounts: maskAmounts);
  }

  static bool _isSensitiveKeyName(String rawKey) {
    final String normalized = rawKey
        .trim()
        .toLowerCase()
        .replaceAll('_', '')
        .replaceAll('-', '');
    return _sensitiveFieldNamesNormalized.contains(normalized);
  }
}

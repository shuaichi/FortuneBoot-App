import 'dart:async';
import 'dart:convert';

import 'package:fortuneboot/core/storage/legacy_storage_migrator.dart';
import 'package:meta/meta.dart';

/// 全维度零敏感产品体验事件计数键权威白名单（共 29 项，严格匹配 `^[a-z0-9_]{2,48}$`）。
@immutable
final class TelemetryEventKeys {
  const TelemetryEventKeys();

  int get totalRegisteredKeys => strictAllowedCounterKeys.length;

  // ── 1. 记账与新交互 (9) ──
  static const String billCreateExpense = 'bill_create_expense';
  static const String billCreateIncome = 'bill_create_income';
  static const String billCreateTransfer = 'bill_create_transfer';
  static const String billCreateRefund = 'bill_create_refund';
  static const String billOrderLinked = 'bill_order_linked';
  static const String gestureTapSwipeRefund = 'gesture_tap_swipe_refund';
  static const String gestureTapSwipeCopy = 'gesture_tap_swipe_copy';
  static const String gestureTabPageSwipe = 'gesture_tab_page_swipe';
  static const String gestureSecondaryEdgePop = 'gesture_secondary_edge_pop';

  // ── 2. 模块触达 (10) ──
  static const String featureDashboardMonthPicker =
      'feature_dashboard_month_picker';
  static const String featureReportDrilldown = 'feature_report_drilldown';
  static const String featureFinanceOrders = 'feature_finance_orders';
  static const String featureGoodsKeeper = 'feature_goods_keeper';
  static const String featureRecurringBills = 'feature_recurring_bills';
  static const String featureFxCurrencies = 'feature_fx_currencies';
  static const String featureMultiSessionSwitch =
      'feature_multi_session_switch';
  static const String featureQrPairSuccess = 'feature_qr_pair_success';
  static const String featureAttachmentGallery = 'feature_attachment_gallery';
  static const String featureAttachmentDocument = 'feature_attachment_document';

  // ── 3. 更新与健康度 (10) ──
  static const String updateCheckPrimaryOk = 'update_check_primary_ok';
  static const String updateCheckGithubFallback =
      'update_check_github_fallback';
  static const String updateCheckFailed = 'update_check_failed';
  static const String updateApkDownloadOk = 'update_apk_download_ok';
  static const String updateApkSha256Mismatch = 'update_apk_sha256_mismatch';
  static const String updateStoreJump = 'update_store_jump';
  static const String coldBootFastUnder500ms = 'cold_boot_fast_under_500ms';
  static const String coldBootNormal500To1000ms =
      'cold_boot_normal_500_1000ms';
  static const String coldBootSlowOver1000ms = 'cold_boot_slow_over_1000ms';
  static const String uncaughtErrorCount = 'uncaught_error_count';

  static const Set<String> strictAllowedCounterKeys = <String>{
    billCreateExpense,
    billCreateIncome,
    billCreateTransfer,
    billCreateRefund,
    billOrderLinked,
    gestureTapSwipeRefund,
    gestureTapSwipeCopy,
    gestureTabPageSwipe,
    gestureSecondaryEdgePop,
    featureDashboardMonthPicker,
    featureReportDrilldown,
    featureFinanceOrders,
    featureGoodsKeeper,
    featureRecurringBills,
    featureFxCurrencies,
    featureMultiSessionSwitch,
    featureQrPairSuccess,
    featureAttachmentGallery,
    featureAttachmentDocument,
    updateCheckPrimaryOk,
    updateCheckGithubFallback,
    updateCheckFailed,
    updateApkDownloadOk,
    updateApkSha256Mismatch,
    updateStoreJump,
    coldBootFastUnder500ms,
    coldBootNormal500To1000ms,
    coldBootSlowOver1000ms,
    uncaughtErrorCount,
  };

  /// 根据冷启动耗时毫秒数分桶对应的计数键。
  static String bucketColdBootDurationMs(int elapsedMs) {
    if (elapsedMs < 500) {
      return coldBootFastUnder500ms;
    }
    if (elapsedMs <= 1000) {
      return coldBootNormal500To1000ms;
    }
    return coldBootSlowOver1000ms;
  }
}

/// 12 项全脱敏客户端状态画像快照（`traits` 字典，严禁包含任何真实私有域名、IP、账号名、Token、分类名或金额）。
@immutable
final class TelemetryTraitsSnapshot {
  const TelemetryTraitsSnapshot({
    this.connectionState = 'UNCONNECTED',
    this.pairingMethod = 'NONE',
    this.sessionCountBucket = '0',
    this.brandTheme = 'vibrantCoral',
    this.themeBrightness = 'SYSTEM',
    this.financeColorMode = 'MODE_A',
    this.postureProfile = 'PHONE_PORTRAIT',
    this.fontScaleBucket = '1.0x',
    this.appLocale = 'zh_CN',
    this.appLockMode = 'OFF',
    this.amountMaskDefault = 'OFF',
    this.leftHandedMode = 'OFF',
  });

  static const String officialDemoHost = 'demo.fortuneboot.com';

  static const Set<String> strictAllowedTraitKeys = <String>{
    'connection_state',
    'pairing_method',
    'session_count_bucket',
    'brand_theme',
    'theme_brightness',
    'finance_color_mode',
    'posture_profile',
    'font_scale_bucket',
    'app_locale',
    'app_lock_mode',
    'amount_mask_default',
    'left_handed_mode',
  };

  static const Set<String> allowedConnectionStates = <String>{
    'UNCONNECTED',
    'DEMO_SERVER',
    'PRIVATE_SERVER',
  };

  static const Set<String> allowedPairingMethods = <String>{
    'QR_SCAN',
    'MANUAL_PIN',
    'DEEP_LINK',
    'PUBLIC_CA',
    'NONE',
  };

  static const Set<String> allowedSessionBuckets = <String>{
    '0',
    '1',
    '2',
    '3+',
  };

  static const Set<String> allowedBrandThemes = <String>{
    'vibrantCoral',
    'emeraldClassic',
    'classicNavy',
    'xuanPaperInk',
    'obsidianGold',
  };

  static const Set<String> allowedThemeBrightness = <String>{
    'LIGHT',
    'DARK',
    'SYSTEM',
  };

  static const Set<String> allowedFinanceColorModes = <String>{
    'MODE_A',
    'MODE_B',
    'MODE_C',
    'MODE_D',
  };

  static const Set<String> allowedPostureProfiles = <String>{
    'PHONE_PORTRAIT',
    'PHONE_LANDSCAPE',
    'FOLDABLE_UNFOLDED',
    'FOLDABLE_HALF',
    'TABLET_DUAL',
    'TABLET_TRIPLE',
  };

  static const Set<String> allowedFontScaleBuckets = <String>{
    '1.0x',
    '1.1-1.3x',
    '1.4-1.9x',
    '2.0-3.0x',
  };

  static const Set<String> allowedAppLockModes = <String>{
    'OFF',
    'PIN_OR_PATTERN',
    'BIOMETRIC',
  };

  static const Set<String> allowedOnOff = <String>{'ON', 'OFF'};

  final String connectionState;
  final String pairingMethod;
  final String sessionCountBucket;
  final String brandTheme;
  final String themeBrightness;
  final String financeColorMode;
  final String postureProfile;
  final String fontScaleBucket;
  final String appLocale;
  final String appLockMode;
  final String amountMaskDefault;
  final String leftHandedMode;

  /// 零敏感域名分类器：仅官方演示站返回 `"DEMO_SERVER"`，一切其他私有域名/IP 统一脱敏为 `"PRIVATE_SERVER"`。
  static String classifyConnectionState({
    required bool hasActiveConnection,
    String? rawServerUrlOrHost,
  }) {
    final String trimmed = (rawServerUrlOrHost ?? '').trim();
    if (!hasActiveConnection || trimmed.isEmpty) {
      return 'UNCONNECTED';
    }
    String host = '';
    final Uri? parsed = Uri.tryParse(
      trimmed.contains('://') ? trimmed : 'https://$trimmed',
    );
    if (parsed != null && parsed.host.trim().isNotEmpty) {
      host = parsed.host.trim().toLowerCase();
    } else {
      host = trimmed.split('/').first.split(':').first.trim().toLowerCase();
    }
    if (host.isEmpty) {
      return 'UNCONNECTED';
    }
    if (host == officialDemoHost) {
      return 'DEMO_SERVER';
    }
    return 'PRIVATE_SERVER';
  }

  static String bucketSessionCount(int count) {
    if (count <= 0) {
      return '0';
    }
    if (count == 1) {
      return '1';
    }
    if (count == 2) {
      return '2';
    }
    return '3+';
  }

  static String bucketFontScale(double scaleFactor) {
    if (scaleFactor <= 1.05) {
      return '1.0x';
    }
    if (scaleFactor < 1.35) {
      return '1.1-1.3x';
    }
    if (scaleFactor < 1.95) {
      return '1.4-1.9x';
    }
    return '2.0-3.0x';
  }

  static String sanitizeBrandTheme(String raw) {
    return allowedBrandThemes.contains(raw) ? raw : 'vibrantCoral';
  }

  static String sanitizePairingMethod(String? raw) {
    final String upper = (raw ?? '').trim().toUpperCase();
    return allowedPairingMethods.contains(upper) ? upper : 'NONE';
  }

  Map<String, String> toSanitizedJson() {
    final String safeConn = allowedConnectionStates.contains(connectionState)
        ? connectionState
        : 'UNCONNECTED';
    final String safePair = sanitizePairingMethod(pairingMethod);
    final String safeSessions =
        allowedSessionBuckets.contains(sessionCountBucket)
            ? sessionCountBucket
            : '0';
    final String safeBrand = sanitizeBrandTheme(brandTheme);
    final String safeBrightness =
        allowedThemeBrightness.contains(themeBrightness)
            ? themeBrightness
            : 'SYSTEM';
    final String safeFinance =
        allowedFinanceColorModes.contains(financeColorMode)
            ? financeColorMode
            : 'MODE_A';
    final String safePosture = allowedPostureProfiles.contains(postureProfile)
        ? postureProfile
        : 'PHONE_PORTRAIT';
    final String safeFont = allowedFontScaleBuckets.contains(fontScaleBucket)
        ? fontScaleBucket
        : '1.0x';
    final String safeLock = allowedAppLockModes.contains(appLockMode)
        ? appLockMode
        : 'OFF';
    final String safeMask =
        allowedOnOff.contains(amountMaskDefault) ? amountMaskDefault : 'OFF';
    final String safeLeft =
        allowedOnOff.contains(leftHandedMode) ? leftHandedMode : 'OFF';
    final String safeLocale =
        RegExp(r'^[a-zA-Z]{2,3}(_[a-zA-Z0-9]{2,4})?$').hasMatch(appLocale)
            ? appLocale
            : 'zh_CN';

    return <String, String>{
      'connection_state': safeConn,
      'pairing_method': safePair,
      'session_count_bucket': safeSessions,
      'brand_theme': safeBrand,
      'theme_brightness': safeBrightness,
      'finance_color_mode': safeFinance,
      'posture_profile': safePosture,
      'font_scale_bucket': safeFont,
      'app_locale': safeLocale,
      'app_lock_mode': safeLock,
      'amount_mask_default': safeMask,
      'left_handed_mode': safeLeft,
    };
  }
}

/// 轻量持久化匿名事件增量累加器（仅在本地累加正整数次数，收到 HTTP 200 后原子扣减已上报 delta）。
class TelemetryCounterAccumulator {
  TelemetryCounterAccumulator({
    LegacyPreferencesDriver? preferencesDriver,
    this.storageKey = defaultStorageKey,
    this.pairingMethodStorageKey = defaultPairingMethodStorageKey,
    this.actionFlushThreshold = defaultActionFlushThreshold,
    this.onFlushThresholdReached,
  }) : _preferencesDriver = preferencesDriver;

  static const String defaultStorageKey =
      'fortune.v3.telemetry.pending_counters_json';
  static const String defaultPairingMethodStorageKey =
      'fortune.v3.telemetry.last_pairing_method';
  static const int defaultActionFlushThreshold = 10;

  /// 当前活跃宿主注册的全局累加器弱钩子（供各层无侵入打点；无活跃实例时零开销静默忽略）。
  static TelemetryCounterAccumulator? activeInstance;

  /// 全局零侵入便捷打点入口。
  static void record(String key, [int delta = 1]) {
    final TelemetryCounterAccumulator? acc = activeInstance;
    if (acc != null) {
      unawaited(acc.increment(key, delta));
    }
  }

  /// 记录最近一次连接配对方式（`"QR_SCAN" | "MANUAL_PIN" | "DEEP_LINK" | "PUBLIC_CA" | "NONE"`）。
  static void recordPairingMethod(String method) {
    final TelemetryCounterAccumulator? acc = activeInstance;
    if (acc != null) {
      unawaited(acc.setLastPairingMethod(method));
    }
  }

  final LegacyPreferencesDriver? _preferencesDriver;
  final String storageKey;
  final String pairingMethodStorageKey;
  final int actionFlushThreshold;
  void Function()? onFlushThresholdReached;

  final Map<String, int> _counters = <String, int>{};
  String _lastPairingMethod = 'NONE';
  bool _hydrated = false;
  Future<void>? _hydratingFuture;

  String get lastPairingMethod => _lastPairingMethod;

  bool get hasPendingCounters => _counters.values.any((int v) => v > 0);

  int get totalPendingCount =>
      _counters.values.fold<int>(0, (int sum, int v) => sum + (v > 0 ? v : 0));

  int countFor(String key) => _counters[key] ?? 0;

  /// 从本地 `LegacyPreferencesDriver` 水合尚未上报成功的残留计数与配对方式。
  Future<void> hydrateFromStorage() {
    if (_hydrated) {
      return Future<void>.value();
    }
    final Future<void>? inflight = _hydratingFuture;
    if (inflight != null) {
      return inflight;
    }
    final Future<void> task = () async {
      _hydrated = true;
      final LegacyPreferencesDriver? prefs = _preferencesDriver;
      if (prefs == null) {
        return;
      }
      try {
        final String? savedMethod =
            await prefs.readString(pairingMethodStorageKey);
        if (savedMethod != null && savedMethod.trim().isNotEmpty) {
          _lastPairingMethod =
              TelemetryTraitsSnapshot.sanitizePairingMethod(savedMethod);
        }
        final String? rawJson = await prefs.readString(storageKey);
        if (rawJson == null || rawJson.trim().isEmpty) {
          return;
        }
        final Object? decoded = jsonDecode(rawJson);
        if (decoded is Map) {
          for (final MapEntry<Object?, Object?> entry in decoded.entries) {
            final String key = '${entry.key}'.trim();
            if (!TelemetryEventKeys.strictAllowedCounterKeys.contains(key)) {
              continue;
            }
            final Object? rawVal = entry.value;
            final int parsed = rawVal is int
                ? rawVal
                : (rawVal is num
                    ? rawVal.toInt()
                    : (int.tryParse('$rawVal') ?? 0));
            if (parsed > 0) {
              _counters[key] = (_counters[key] ?? 0) + parsed;
            }
          }
        }
      } on Object {
        // 本地偏好损坏时静默自愈清零，绝不影响主流程
      } finally {
        _hydratingFuture = null;
      }
    }();
    _hydratingFuture = task;
    return task;
  }

  Future<void> setLastPairingMethod(String method) async {
    final String sanitized =
        TelemetryTraitsSnapshot.sanitizePairingMethod(method);
    _lastPairingMethod = sanitized;
    final LegacyPreferencesDriver? prefs = _preferencesDriver;
    if (prefs == null) {
      return;
    }
    try {
      await prefs.writeString(pairingMethodStorageKey, sanitized);
    } on Object {
      // 静默忽略持久化错误
    }
  }

  /// 累加指定白名单事件次数（同步更新内存态以便瞬时读取，异步落盘并在达阈值时回调触发上报）。
  Future<void> increment(String key, [int delta = 1]) {
    if (delta <= 0 ||
        !TelemetryEventKeys.strictAllowedCounterKeys.contains(key)) {
      return Future<void>.value();
    }
    _counters[key] = (_counters[key] ?? 0) + delta;
    final bool crossedThreshold =
        actionFlushThreshold > 0 && totalPendingCount >= actionFlushThreshold;
    final Future<void> persistFuture = _persistSnapshotQuietly();
    if (crossedThreshold) {
      onFlushThresholdReached?.call();
    }
    return persistFuture;
  }

  /// 导出当前所有 `> 0` 的待上报计数不可变快照（按字典序稳定排列）。
  Map<String, int> snapshotPositiveCounters() {
    final List<String> keys = _counters.keys
        .where((String k) => (_counters[k] ?? 0) > 0)
        .toList()
      ..sort();
    final Map<String, int> out = <String, int>{};
    for (final String k in keys) {
      final int v = _counters[k] ?? 0;
      if (v > 0) {
        out[k] = v;
      }
    }
    return Map<String, int>.unmodifiable(out);
  }

  /// 收到服务端 HTTP `200` 回执后，原子扣减本次已上报成功的 `reportedDeltas`（保留在途期间新产生的增量）。
  Future<void> subtractReportedDeltas(Map<String, int> reportedDeltas) {
    if (reportedDeltas.isEmpty) {
      return Future<void>.value();
    }
    for (final MapEntry<String, int> entry in reportedDeltas.entries) {
      final int sent = entry.value;
      if (sent <= 0) {
        continue;
      }
      final int current = _counters[entry.key] ?? 0;
      final int remaining = current - sent;
      if (remaining > 0) {
        _counters[entry.key] = remaining;
      } else {
        _counters.remove(entry.key);
      }
    }
    return _persistSnapshotQuietly();
  }

  Future<void> _persistSnapshotQuietly() async {
    final LegacyPreferencesDriver? prefs = _preferencesDriver;
    if (prefs == null) {
      return;
    }
    final Map<String, int> snap = snapshotPositiveCounters();
    try {
      await prefs.writeString(storageKey, jsonEncode(snap));
    } on Object {
      // 静默忽略持久化错误
    }
  }
}

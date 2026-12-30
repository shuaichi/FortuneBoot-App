import 'dart:math';
import 'dart:typed_data';

import 'package:fortuneboot/core/network/async_mutex.dart';
import 'package:fortuneboot/core/platform/secure_vault_port.dart';

/// 持久化随机匿名安装标识仓库（`L4B` `lib/core/telemetry/`）。
///
/// 【隐私合规与生命周期保护约束 / 防误报】
/// 1. 100% 纯 Dart `Random.secure()` 密码学安全随机数生成符合 RFC 4122 标准的随机小写 UUID v4，
///    绝不读取任何硬件设备指纹（零 IDFA、IDFV、IMEI、Android ID、MAC 地址），完全符合 Apple App Store
///    第一方匿名安装诊断标识规范（无需弹 ATT 追踪授权框）；
/// 2. 独占 `VaultNamespace.telemetryInstallId` (`telemetry_install_id`) 物理隔离键：用户退出登录（`logout`）、
///    切换多服务器会话（`MultiSessionVaultStore`）、修改密码或单站点账号自助注销时，均不会触碰本命名空间，
///    确保同一台客户端切换不同私有服务器时保持恒定 `installId`，避免被生态统计中枢重复计为多台新增设备；
/// 3. 首次读取或生成后即驻留内存 `_cachedInstallId`，后续双通道（主动心跳 + `/app-version.json` 请求头）零重复磁盘 I/O。
class AnonymousInstallIdStore {
  AnonymousInstallIdStore({
    required SecureVaultPort secureVault,
    Random? secureRandom,
  })  : _secureVault = secureVault,
        _secureRandom = secureRandom;

  static const String storageKey = 'telemetry_install_id';

  static final RegExp _canonicalLowercaseUuidV4Regex = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );

  static const String _hexDigits = '0123456789abcdef';

  final SecureVaultPort _secureVault;
  final Random? _secureRandom;
  final AsyncMutex _initMutex = AsyncMutex();

  String? _cachedInstallId;

  /// 已加载进内存的匿名 `installId`（尚未读取时为 `null`）。
  String? get cachedInstallId => _cachedInstallId;

  /// 校验候选字符串是否为严格符合 RFC 4122 标准的小写随机 UUID v4。
  static bool isValidRfc4122UuidV4(String? candidate) {
    if (candidate == null) {
      return false;
    }
    return _canonicalLowercaseUuidV4Regex.hasMatch(candidate);
  }

  /// 使用纯 Dart 密码学安全随机源 `Random.secure()` 生成符合 RFC 4122 标准的小写 UUID v4。
  static String generateRfc4122UuidV4({Random? secureRandom}) {
    final Random rng = secureRandom ?? Random.secure();
    final Uint8List bytes = Uint8List(16);
    for (int i = 0; i < 16; i++) {
      bytes[i] = rng.nextInt(256);
    }
    // RFC 4122 §4.4: time_hi_and_version 高 4 位固定为 0100 (version 4)
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    // RFC 4122 §4.4: clock_seq_hi_and_reserved 高 2 位固定为 10 (variant 1: 8/9/a/b)
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < 16; i++) {
      if (i == 4 || i == 6 || i == 8 || i == 10) {
        buffer.write('-');
      }
      final int b = bytes[i];
      buffer
        ..write(_hexDigits[(b >> 4) & 0x0f])
        ..write(_hexDigits[b & 0x0f]);
    }
    return buffer.toString();
  }

  /// 获取或首次生成持久化匿名 `installId`（并发单飞 + 内存一级缓存）。
  Future<String> getOrCreateInstallId() {
    final String? fastCached = _cachedInstallId;
    if (fastCached != null && isValidRfc4122UuidV4(fastCached)) {
      return Future<String>.value(fastCached);
    }

    return _initMutex.synchronized<String>(() async {
      final String? rechecked = _cachedInstallId;
      if (rechecked != null && isValidRfc4122UuidV4(rechecked)) {
        return rechecked;
      }

      String? storedRaw;
      try {
        storedRaw = await _secureVault.read(
          namespace: VaultNamespace.telemetryInstallId,
          key: storageKey,
        );
      } on Object {
        storedRaw = null;
      }

      final String? normalizedStored = storedRaw?.trim().toLowerCase();
      if (normalizedStored != null && isValidRfc4122UuidV4(normalizedStored)) {
        if (storedRaw != normalizedStored) {
          try {
            await _secureVault.write(
              namespace: VaultNamespace.telemetryInstallId,
              key: storageKey,
              value: normalizedStored,
            );
          } on Object {
            // 底层金库瞬态只读/锁异常静默容错，不影响当前会话正常返回已归一化标识
          }
        }
        _cachedInstallId = normalizedStored;
        return normalizedStored;
      }

      final String generated = generateRfc4122UuidV4(
        secureRandom: _secureRandom,
      );
      try {
        await _secureVault.write(
          namespace: VaultNamespace.telemetryInstallId,
          key: storageKey,
          value: generated,
        );
      } on Object {
        // 若极端设备上硬件密钥库暂不可写，仍在当前进程生命周期内保持内存稳定一致，0 异常上抛
      }
      _cachedInstallId = generated;
      return generated;
    });
  }
}

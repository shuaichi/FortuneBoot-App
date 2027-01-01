import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/contracts/request_scope_snapshot.dart';
import 'package:fortuneboot/core/network/async_mutex.dart';
import 'package:fortuneboot/core/platform/secure_vault_port.dart';
import 'package:fortuneboot/core/security/active_session_vault.dart';
import 'package:fortuneboot/core/security/saved_login_credential_vault.dart';
import 'package:meta/meta.dart';

/// 多服务器 / 多账号保留登录态秒级快切会话快照实体（持久化于 `VaultNamespace.multiSessionVault`）。
///
/// 唯一会话槽键：`profileId = "<serverOrigin><apiPathPrefix>::<userId>"`。
@immutable
class MultiSessionEntry extends Equatable {
  const MultiSessionEntry({
    required this.profileId,
    required this.serverOrigin,
    required this.serverId,
    required this.apiPathPrefix,
    required this.userId,
    required this.username,
    required this.nickname,
    required this.jwtToken,
    required this.jwtExpiresAtEpochSeconds,
    required this.lastActiveAt,
    this.apiVersion = '',
    this.serverTimezone = kDefaultServerTimezone,
    this.avatar,
    this.groupId,
    this.groupRoleCode,
    this.groupName = '',
    this.bookId,
    this.bookName = '',
    this.baseCurrency = 'CNY',
    this.cachedUserInfoJson,
  });

  factory MultiSessionEntry.fromJsonMap(Map<Object?, Object?> map) {
    final String origin = map['serverOrigin']?.toString() ?? '';
    final String prefix = map['apiPathPrefix']?.toString() ?? '';
    final int uid = (map['userId'] as num?)?.toInt() ?? 0;
    final String rawProfileId = map['profileId']?.toString() ?? '';
    final String computedProfileId = rawProfileId.isNotEmpty
        ? rawProfileId
        : buildProfileId(
            serverOriginUrl: origin,
            apiPathPrefix: prefix,
            userId: uid,
          );
    final String jwt = map['jwtToken']?.toString() ?? '';
    final int exp = (map['jwtExpiresAtEpochSeconds'] as num?)?.toInt() ??
        ActiveSessionVault.extractJwtExpOrConservativeFallback(jwt);
    return MultiSessionEntry(
      profileId: computedProfileId,
      serverOrigin: origin,
      serverId: map['serverId']?.toString() ??
          SavedLoginCredentialVault.resolveOriginId(origin),
      apiPathPrefix: prefix,
      apiVersion: map['apiVersion']?.toString() ?? '',
      serverTimezone:
          map['serverTimezone']?.toString() ?? kDefaultServerTimezone,
      userId: uid,
      username: map['username']?.toString() ?? '',
      nickname: map['nickname']?.toString() ?? '',
      avatar: map['avatar']?.toString(),
      jwtToken: jwt,
      jwtExpiresAtEpochSeconds: exp,
      groupId: (map['groupId'] as num?)?.toInt(),
      groupRoleCode: (map['groupRoleCode'] as num?)?.toInt(),
      groupName: map['groupName']?.toString() ?? '',
      bookId: (map['bookId'] as num?)?.toInt(),
      bookName: map['bookName']?.toString() ?? '',
      baseCurrency: map['baseCurrency']?.toString() ?? 'CNY',
      cachedUserInfoJson: map['cachedUserInfoJson']?.toString(),
      lastActiveAt: map['lastActiveAt']?.toString() ?? '',
    );
  }

  /// 生成规范化多会话槽位主键：`<serverOrigin><apiPathPrefix>::<userId>`。
  static String buildProfileId({
    required String serverOriginUrl,
    required String apiPathPrefix,
    required int userId,
  }) {
    final String scopeKey = SavedLoginCredentialVault.canonicalServerScopeKey(
      serverOriginUrl: serverOriginUrl,
      apiPathPrefix: apiPathPrefix,
    );
    return '$scopeKey::$userId';
  }

  final String profileId;
  final String serverOrigin;
  final String serverId;
  final String apiPathPrefix;
  final String apiVersion;
  final String serverTimezone;
  final int userId;
  final String username;
  final String nickname;
  final String? avatar;
  final String jwtToken;
  final int jwtExpiresAtEpochSeconds;
  final int? groupId;
  final int? groupRoleCode;
  final String groupName;
  final int? bookId;
  final String bookName;
  final String baseCurrency;
  final String? cachedUserInfoJson;
  final String lastActiveAt;

  /// 展示名称优先取非空昵称，否则回退登录用户名。
  String get displayName =>
      nickname.trim().isNotEmpty ? nickname.trim() : username.trim();

  /// 用于设置中心顶部账号卡与切换抽屉的精简服务器域名/端口展示（如 `demo.fortuneboot.com` 或 `home.fortuneboot.com:46084`）。
  String get serverHostDisplay {
    final Uri? uri = Uri.tryParse(serverOrigin);
    if (uri != null && uri.host.isNotEmpty) {
      final bool hasCustomPort = uri.hasPort &&
          !((uri.scheme == 'https' && uri.port == 443) ||
              (uri.scheme == 'http' && uri.port == 80));
      return hasCustomPort ? '${uri.host}:${uri.port}' : uri.host;
    }
    return serverId;
  }

  MultiSessionEntry copyWith({
    String? serverOrigin,
    String? serverId,
    String? apiPathPrefix,
    String? apiVersion,
    String? serverTimezone,
    String? username,
    String? nickname,
    String? avatar,
    bool clearAvatar = false,
    String? jwtToken,
    int? jwtExpiresAtEpochSeconds,
    int? groupId,
    int? groupRoleCode,
    String? groupName,
    int? bookId,
    String? bookName,
    String? baseCurrency,
    String? cachedUserInfoJson,
    String? lastActiveAt,
  }) {
    final String nextOrigin = serverOrigin ?? this.serverOrigin;
    final String nextPrefix = apiPathPrefix ?? this.apiPathPrefix;
    return MultiSessionEntry(
      profileId: buildProfileId(
        serverOriginUrl: nextOrigin,
        apiPathPrefix: nextPrefix,
        userId: userId,
      ),
      serverOrigin: nextOrigin,
      serverId: serverId ?? this.serverId,
      apiPathPrefix: nextPrefix,
      apiVersion: apiVersion ?? this.apiVersion,
      serverTimezone: serverTimezone ?? this.serverTimezone,
      userId: userId,
      username: username ?? this.username,
      nickname: nickname ?? this.nickname,
      avatar: clearAvatar ? null : (avatar ?? this.avatar),
      jwtToken: jwtToken ?? this.jwtToken,
      jwtExpiresAtEpochSeconds:
          jwtExpiresAtEpochSeconds ?? this.jwtExpiresAtEpochSeconds,
      groupId: groupId ?? this.groupId,
      groupRoleCode: groupRoleCode ?? this.groupRoleCode,
      groupName: groupName ?? this.groupName,
      bookId: bookId ?? this.bookId,
      bookName: bookName ?? this.bookName,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      cachedUserInfoJson: cachedUserInfoJson ?? this.cachedUserInfoJson,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
    );
  }

  Map<String, Object?> toJsonMap() => <String, Object?>{
        'profileId': profileId,
        'serverOrigin': serverOrigin,
        'serverId': serverId,
        'apiPathPrefix': apiPathPrefix,
        'apiVersion': apiVersion,
        'serverTimezone': serverTimezone,
        'userId': userId,
        'username': username,
        'nickname': nickname,
        'avatar': avatar,
        'jwtToken': jwtToken,
        'jwtExpiresAtEpochSeconds': jwtExpiresAtEpochSeconds,
        'groupId': groupId,
        'groupRoleCode': groupRoleCode,
        'groupName': groupName,
        'bookId': bookId,
        'bookName': bookName,
        'baseCurrency': baseCurrency,
        'cachedUserInfoJson': cachedUserInfoJson,
        'lastActiveAt': lastActiveAt,
      };

  @override
  List<Object?> get props => <Object?>[
        profileId,
        serverOrigin,
        serverId,
        apiPathPrefix,
        apiVersion,
        serverTimezone,
        userId,
        username,
        nickname,
        avatar,
        jwtToken,
        jwtExpiresAtEpochSeconds,
        groupId,
        groupRoleCode,
        groupName,
        bookId,
        bookName,
        baseCurrency,
        cachedUserInfoJson,
        lastActiveAt,
      ];
}

/// 多服务器 / 多账号活跃会话硬件加密保管仓（`VaultNamespace.multiSessionVault`）。
///
/// 【工程约束 / 防误报】：
/// 1. 所有多站点 JWT 100% 仅保存在 `SecureVaultPort` 硬件金库中，零 `SharedPreferences` 落盘；
/// 2. 切换站点或「+ 登录其他服务器或新账号」绝不销毁原站点记录与 Token；
/// 3. 显式退出当前账号或移除非当前会话时移除对应 `profileId` 记录；
/// 4. 严守 `G-M1-04` 换证防撕裂（换证时提取并清空该 `originId` 下全部会话送入 `ServerRevocationOutboxStore`）
///    与 `G-M5-04` 永久注销账号零残留物理擦除；
/// 5. 全量读写校验闭环统一经由非重入 `_mutex` (`AsyncMutex`) FIFO 串行化，内部统一调用 `_*Unlocked` 私有实现（严禁锁内重入公开方法），
///    彻底根除手机端重新登录 / 会话切换期间 `ActiveScopeCubit` 流监听 `unawaited(updateScopeSnapshot)` 与 `upsertSession`
///    并发交错覆写同一硬件金库键导致的 `MultiSessionVaultStore 落盘逐字节回读比对失败`。
class MultiSessionVaultStore {
  MultiSessionVaultStore({
    required SecureVaultPort secureVault,
    AsyncMutex? writeMutex,
  })  : _vault = secureVault,
        _mutex = writeMutex ?? AsyncMutex();

  static const String storageKey = 'fortune.v3.multi_session_vault.list_v1';

  final SecureVaultPort _vault;
  final AsyncMutex _mutex;
  final StreamController<List<MultiSessionEntry>> _sessionsController =
      StreamController<List<MultiSessionEntry>>.broadcast();

  List<MultiSessionEntry> _mirror = const <MultiSessionEntry>[];

  /// 内存同步快照（按 `lastActiveAt` 降序排列，供设置中心角标与切换抽屉瞬时渲染）。
  List<MultiSessionEntry> get cachedSessions => _mirror;

  /// 会话列表变更广播流。
  Stream<List<MultiSessionEntry>> get sessionsStream =>
      _sessionsController.stream;

  /// 从硬件金库加载全部已保存的活跃会话快照。
  Future<List<MultiSessionEntry>> loadAllSessions() {
    return _mutex.synchronized(_loadAllSessionsUnlocked);
  }

  Future<List<MultiSessionEntry>> _loadAllSessionsUnlocked() async {
    final String? raw = await _vault.read(
      namespace: VaultNamespace.multiSessionVault,
      key: storageKey,
    );
    if (raw == null || raw.trim().isEmpty) {
      _mirror = const <MultiSessionEntry>[];
      _emitSessions();
      return _mirror;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) {
        _mirror = const <MultiSessionEntry>[];
        _emitSessions();
        return _mirror;
      }
      final List<MultiSessionEntry> parsed = <MultiSessionEntry>[];
      for (final Object? item in decoded) {
        if (item is Map) {
          final MultiSessionEntry entry = MultiSessionEntry.fromJsonMap(item);
          if (entry.jwtToken.trim().isNotEmpty &&
              entry.serverOrigin.trim().isNotEmpty &&
              entry.userId > 0) {
            parsed.add(entry);
          }
        }
      }
      _mirror = _sortByLastActiveDesc(parsed);
      _emitSessions();
      return _mirror;
    } on FormatException {
      _mirror = const <MultiSessionEntry>[];
      _emitSessions();
      return _mirror;
    }
  }

  /// 按 `profileId` 查找已保存会话。
  MultiSessionEntry? findByProfileId(String profileId) {
    for (final MultiSessionEntry entry in _mirror) {
      if (entry.profileId == profileId) {
        return entry;
      }
    }
    return null;
  }

  /// 新增或更新活跃会话快照并执行逐字节回读确认。
  Future<MultiSessionEntry> upsertSession(MultiSessionEntry entry) {
    return _mutex.synchronized(() async {
      await _loadAllSessionsUnlocked();
      final String cleanOrigin = _normalizeOriginOnly(entry.serverOrigin);
      final String cleanPrefix = _normalizePrefixOnly(entry.apiPathPrefix);
      final MultiSessionEntry normalized = entry.copyWith(
        serverOrigin: cleanOrigin,
        serverId: entry.serverId.trim().isNotEmpty
            ? entry.serverId.trim()
            : SavedLoginCredentialVault.resolveOriginId(cleanOrigin),
        apiPathPrefix: cleanPrefix,
        lastActiveAt: entry.lastActiveAt.trim().isNotEmpty
            ? entry.lastActiveAt
            : DateTime.now().toUtc().toIso8601String(),
      );

      final List<MultiSessionEntry> updated = _mirror
          .where((MultiSessionEntry e) => e.profileId != normalized.profileId)
          .toList()
        ..add(normalized);
      await _writeListAndVerifyUnlocked(updated);
      return normalized;
    });
  }

  /// 当响应头触发滑动 Token 刷新时，同步更新多会话保管仓内的最新 JWT。
  Future<void> updateRotatedJwt({
    required String serverId,
    required int userId,
    required String newJwtToken,
    int? jwtExpiresAtEpochSeconds,
  }) {
    final String cleanJwt = newJwtToken.trim();
    if (cleanJwt.isEmpty) {
      return Future<void>.value();
    }
    return _mutex.synchronized(() async {
      await _loadAllSessionsUnlocked();
      bool changed = false;
      final int expSec = jwtExpiresAtEpochSeconds ??
          ActiveSessionVault.extractJwtExpOrConservativeFallback(cleanJwt);
      final List<MultiSessionEntry> next =
          _mirror.map((MultiSessionEntry entry) {
        if (entry.serverId == serverId && entry.userId == userId) {
          if (entry.jwtToken == cleanJwt &&
              entry.jwtExpiresAtEpochSeconds == expSec) {
            return entry;
          }
          changed = true;
          return entry.copyWith(
            jwtToken: cleanJwt,
            jwtExpiresAtEpochSeconds: expSec,
            lastActiveAt: DateTime.now().toUtc().toIso8601String(),
          );
        }
        return entry;
      }).toList();
      if (changed) {
        await _writeListAndVerifyUnlocked(next);
      }
    });
  }

  /// 当用户切换分组或默认账本时，同步刷新该会话的上次活跃账本作用域快照。
  ///
  /// 【工程约束 / 防误报】当作用域 6 元组均未发生实质变化（例如记账后仅递增 `bookRevision`）时跳过无意义的硬件金库落盘，
  /// 既消除高频 Keychain / Keystore / HUKS I/O 抖动，又避免无谓改写 `lastActiveAt`。
  Future<void> updateScopeSnapshot({
    required String serverId,
    required int userId,
    int? groupId,
    int? groupRoleCode,
    String? groupName,
    int? bookId,
    String? bookName,
    String? baseCurrency,
  }) {
    return _mutex.synchronized(() async {
      await _loadAllSessionsUnlocked();
      bool changed = false;
      final List<MultiSessionEntry> next =
          _mirror.map((MultiSessionEntry entry) {
        if (entry.serverId == serverId && entry.userId == userId) {
          final int? nextGroupId = groupId ?? entry.groupId;
          final int? nextRoleCode = groupRoleCode ?? entry.groupRoleCode;
          final String nextGroupName = groupName ?? entry.groupName;
          final int? nextBookId = bookId ?? entry.bookId;
          final String nextBookName = bookName ?? entry.bookName;
          final String nextCurrency = baseCurrency ?? entry.baseCurrency;
          if (nextGroupId == entry.groupId &&
              nextRoleCode == entry.groupRoleCode &&
              nextGroupName == entry.groupName &&
              nextBookId == entry.bookId &&
              nextBookName == entry.bookName &&
              nextCurrency == entry.baseCurrency) {
            return entry;
          }
          changed = true;
          return entry.copyWith(
            groupId: nextGroupId,
            groupRoleCode: nextRoleCode,
            groupName: nextGroupName,
            bookId: nextBookId,
            bookName: nextBookName,
            baseCurrency: nextCurrency,
            lastActiveAt: DateTime.now().toUtc().toIso8601String(),
          );
        }
        return entry;
      }).toList();
      if (changed) {
        await _writeListAndVerifyUnlocked(next);
      }
    });
  }

  /// 当用户修改昵称、头像或刷新 `/getInfo` 个人资料时同步更新快照。
  Future<void> updateUserProfileSnapshot({
    required String serverId,
    required int userId,
    String? username,
    String? nickname,
    String? avatar,
    bool clearAvatar = false,
    String? cachedUserInfoJson,
  }) {
    return _mutex.synchronized(() async {
      await _loadAllSessionsUnlocked();
      bool changed = false;
      final List<MultiSessionEntry> next =
          _mirror.map((MultiSessionEntry entry) {
        if (entry.serverId == serverId && entry.userId == userId) {
          final MultiSessionEntry updatedEntry = entry.copyWith(
            username: username,
            nickname: nickname,
            avatar: avatar,
            clearAvatar: clearAvatar,
            cachedUserInfoJson: cachedUserInfoJson,
          );
          if (updatedEntry == entry) {
            return entry;
          }
          changed = true;
          return updatedEntry;
        }
        return entry;
      }).toList();
      if (changed) {
        await _writeListAndVerifyUnlocked(next);
      }
    });
  }

  /// 显式退出或从切换抽屉移除指定 `profileId` 会话，并回读确认该会话已彻底删除。
  Future<MultiSessionEntry?> removeSession(String profileId) {
    return _mutex.synchronized(() async {
      await _loadAllSessionsUnlocked();
      MultiSessionEntry? removed;
      final List<MultiSessionEntry> remaining = <MultiSessionEntry>[];
      for (final MultiSessionEntry entry in _mirror) {
        if (entry.profileId == profileId) {
          removed = entry;
        } else {
          remaining.add(entry);
        }
      }
      if (removed != null) {
        await _writeListAndVerifyUnlocked(remaining);
      }
      return removed;
    });
  }

  /// `G-M1-04` 自签证书轮换联动：提取并物理清除目标 `originId` 下所有缓存会话（供送入 `ServerRevocationOutboxStore` 吊销，彻底阻断新证书配旧票撕裂）。
  Future<List<MultiSessionEntry>> extractAndPurgeAllForServerOrigin({
    required String serverOriginId,
  }) {
    return _mutex.synchronized(() async {
      await _loadAllSessionsUnlocked();
      final String target = serverOriginId.trim().toLowerCase();
      final List<MultiSessionEntry> extracted = <MultiSessionEntry>[];
      final List<MultiSessionEntry> kept = <MultiSessionEntry>[];
      for (final MultiSessionEntry entry in _mirror) {
        if (entry.serverId.trim().toLowerCase() == target) {
          extracted.add(entry);
        } else {
          kept.add(entry);
        }
      }
      if (extracted.isNotEmpty) {
        await _writeListAndVerifyUnlocked(kept);
        final List<MultiSessionEntry> latest = await _loadAllSessionsUnlocked();
        final int residual =
            _countRemainingForServerOriginFrom(latest, serverOriginId);
        if (residual != 0) {
          throw StateError(
            'MultiSessionVaultStore 换证清理 $serverOriginId 后回读仍残留 $residual 条会话',
          );
        }
      }
      return extracted;
    });
  }

  /// 统计目标 `originId` 在多会话仓中的剩余会话条数。
  Future<int> countRemainingForServerOrigin({
    required String serverOriginId,
  }) {
    return _mutex.synchronized(() async {
      final List<MultiSessionEntry> latest = await _loadAllSessionsUnlocked();
      return _countRemainingForServerOriginFrom(latest, serverOriginId);
    });
  }

  int _countRemainingForServerOriginFrom(
    List<MultiSessionEntry> items,
    String serverOriginId,
  ) {
    final String target = serverOriginId.trim().toLowerCase();
    return items
        .where(
          (MultiSessionEntry e) => e.serverId.trim().toLowerCase() == target,
        )
        .length;
  }

  /// `G-M5-04` 永久注销账号联动：物理擦除目标 `(serverOriginId, userId)` 的全部多会话密文快照并校验 `0` 残留。
  Future<int> purgeForUserScopeAndVerifyEmpty({
    required String serverOriginId,
    required int userId,
    String? username,
  }) {
    return _mutex.synchronized(() async {
      await _loadAllSessionsUnlocked();
      final String cleanOrigin = serverOriginId.trim().toLowerCase();
      final String cleanUser = (username ?? '').trim().toLowerCase();
      final List<MultiSessionEntry> kept =
          _mirror.where((MultiSessionEntry entry) {
        final bool sameOrigin =
            entry.serverId.trim().toLowerCase() == cleanOrigin;
        if (!sameOrigin) {
          return true;
        }
        final bool sameUserId = entry.userId == userId;
        final bool sameUsername = cleanUser.isNotEmpty &&
            entry.username.trim().toLowerCase() == cleanUser;
        return !(sameUserId || sameUsername);
      }).toList();
      await _writeListAndVerifyUnlocked(kept);
      final List<MultiSessionEntry> latest = await _loadAllSessionsUnlocked();
      return _countRemainingForUserScopeFrom(
        latest,
        serverOriginId: serverOriginId,
        userId: userId,
        username: username,
      );
    });
  }

  /// 统计目标 `(serverOriginId, userId)` 在多会话仓中的残留条数（供 `G-M5-04` 擦除报告审计）。
  Future<int> countRemainingForUserScope({
    required String serverOriginId,
    required int userId,
    String? username,
  }) {
    return _mutex.synchronized(() async {
      final List<MultiSessionEntry> latest = await _loadAllSessionsUnlocked();
      return _countRemainingForUserScopeFrom(
        latest,
        serverOriginId: serverOriginId,
        userId: userId,
        username: username,
      );
    });
  }

  int _countRemainingForUserScopeFrom(
    List<MultiSessionEntry> items, {
    required String serverOriginId,
    required int userId,
    String? username,
  }) {
    final String cleanOrigin = serverOriginId.trim().toLowerCase();
    final String cleanUser = (username ?? '').trim().toLowerCase();
    int count = 0;
    for (final MultiSessionEntry entry in items) {
      if (entry.serverId.trim().toLowerCase() != cleanOrigin) {
        continue;
      }
      final bool sameId = entry.userId == userId;
      final bool sameName = cleanUser.isNotEmpty &&
          entry.username.trim().toLowerCase() == cleanUser;
      if (sameId || sameName) {
        count += 1;
      }
    }
    return count;
  }

  Future<void> _writeListAndVerifyUnlocked(
    List<MultiSessionEntry> entries,
  ) async {
    final List<MultiSessionEntry> sorted = _sortByLastActiveDesc(entries);
    if (sorted.isEmpty) {
      await _vault.delete(
        namespace: VaultNamespace.multiSessionVault,
        key: storageKey,
      );
      final String? readback = await _vault.read(
        namespace: VaultNamespace.multiSessionVault,
        key: storageKey,
      );
      if (readback != null && readback.trim().isNotEmpty) {
        throw StateError('MultiSessionVaultStore 清空后回读仍非空');
      }
      _mirror = const <MultiSessionEntry>[];
      _emitSessions();
      return;
    }

    final String encoded = jsonEncode(
      sorted.map((MultiSessionEntry e) => e.toJsonMap()).toList(),
    );
    await _vault.write(
      namespace: VaultNamespace.multiSessionVault,
      key: storageKey,
      value: encoded,
    );
    final String? readback = await _vault.read(
      namespace: VaultNamespace.multiSessionVault,
      key: storageKey,
    );
    if (readback != encoded) {
      throw StateError('MultiSessionVaultStore 落盘逐字节回读比对失败');
    }
    _mirror = List<MultiSessionEntry>.unmodifiable(sorted);
    _emitSessions();
  }

  static List<MultiSessionEntry> _sortByLastActiveDesc(
    List<MultiSessionEntry> items,
  ) {
    final List<MultiSessionEntry> copy = List<MultiSessionEntry>.from(items);
    copy.sort((MultiSessionEntry a, MultiSessionEntry b) {
      final int cmp = b.lastActiveAt.compareTo(a.lastActiveAt);
      if (cmp != 0) {
        return cmp;
      }
      return a.profileId.compareTo(b.profileId);
    });
    return copy;
  }

  static String _normalizeOriginOnly(String rawOrigin) {
    return SavedLoginCredentialVault.canonicalServerScopeKey(
      serverOriginUrl: rawOrigin,
    );
  }

  static String _normalizePrefixOnly(String rawPrefix) {
    String clean = rawPrefix.trim();
    while (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    if (clean.isNotEmpty && !clean.startsWith('/')) {
      clean = '/$clean';
    }
    return clean;
  }

  void _emitSessions() {
    if (!_sessionsController.isClosed) {
      _sessionsController.add(_mirror);
    }
  }

  Future<void> dispose() async {
    await _sessionsController.close();
  }
}

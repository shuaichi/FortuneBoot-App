import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 五元组双槽草稿箱与弱网未决提交持久化槽位枚举（严格对齐《卷 A-02 §4.3》与《卷 C-01 §8.2 图 8B / §8.4 图 8D》）。
enum DraftSlotKind {
  /// 新建记账草稿槽（`serverId::userId::groupId::bookId::create`）。
  create('create'),

  /// 编辑存量流水草稿槽（`serverId::userId::groupId::bookId::edit`）。
  edit('edit'),

  /// 弱网超时未决提交持久化锁定槽（`serverId::userId::groupId::bookId::pending`）。
  pending('pending');

  const DraftSlotKind(this.wireKey);

  /// 兼容历史同义静态别名。
  static const DraftSlotKind primary = create;
  static const DraftSlotKind secondary = edit;

  final String wireKey;

  bool get isDraftSlot => this == DraftSlotKind.create || this == DraftSlotKind.edit;

  static DraftSlotKind? tryParse(String? raw) {
    if (raw == null) {
      return null;
    }
    final String clean = raw.trim().toLowerCase();
    return switch (clean) {
      'create' || 'primary' => DraftSlotKind.create,
      'edit' || 'secondary' => DraftSlotKind.edit,
      'pending' => DraftSlotKind.pending,
      _ => null,
    };
  }
}

/// 不可变五元组隔离加密槽位键 `serverId::userId::groupId::bookId::{create|edit|pending}`。
///
/// 【工程约束 / 防误报】
/// [canonicalFiveTuple] 的 UTF-8 字节即 [aadBytes]，在 `Aes256GcmCipher` 加解密时作为
/// `AAD`（Additional Authenticated Data）强绑定：将账本 `B1` 的密文强行复制到账本 `B2`
/// 或其他用户/其他槽位键名下读取时，因 `AAD` 失配 100% 触发 `CipherAuthenticationFailedException`。
@immutable
class DraftSlotKey extends Equatable {
  const DraftSlotKey({
    required this.serverId,
    required this.userId,
    required this.groupId,
    required this.bookId,
    required this.slot,
  });

  static DraftSlotKey? tryParseCanonical(String raw) {
    final List<String> parts = raw.trim().split('::');
    if (parts.length != 5) {
      return null;
    }
    final String sId = parts[0].trim();
    final int? uId = int.tryParse(parts[1]);
    final int? gId = int.tryParse(parts[2]);
    final int? bId = int.tryParse(parts[3]);
    final DraftSlotKind? parsedSlot = DraftSlotKind.tryParse(parts[4]);
    if (sId.isEmpty ||
        uId == null ||
        uId <= 0 ||
        gId == null ||
        gId <= 0 ||
        bId == null ||
        bId <= 0 ||
        parsedSlot == null) {
      return null;
    }
    return DraftSlotKey(
      serverId: sId,
      userId: uId,
      groupId: gId,
      bookId: bId,
      slot: parsedSlot,
    );
  }

  final String serverId;
  final int userId;
  final int groupId;
  final int bookId;
  final DraftSlotKind slot;

  String get normalizedServerId => serverId.trim();

  /// 标准不可变五元组标识串：`serverId::userId::groupId::bookId::{create|edit|pending}`。
  String get canonicalFiveTuple =>
      '$normalizedServerId::$userId::$groupId::$bookId::${slot.wireKey}';

  /// 传入 `Aes256GcmCipher` 的强绑定五元组 `AAD` 字节序列。
  Uint8List get aadBytes =>
      Uint8List.fromList(utf8.encode(canonicalFiveTuple));

  /// 底层键值持久化物理存储键。
  String toStorageKey() => 'fortune.v3.enc_slot::$canonicalFiveTuple';

  @override
  List<Object?> get props => <Object?>[
        normalizedServerId,
        userId,
        groupId,
        bookId,
        slot,
      ];
}

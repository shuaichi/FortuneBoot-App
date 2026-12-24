import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 双槽草稿箱槽位枚举（主编辑槽 + 暂存对比槽）。
enum DraftSlotKind {
  primary('primary'),
  secondary('secondary');

  const DraftSlotKind(this.wireKey);
  final String wireKey;
}

/// 五元组隔离加密草稿键 `(serverId, userId, groupId, bookId, slot)`（对齐《卷 C-02 M3 范围 3》）。
@immutable
class DraftSlotKey extends Equatable {
  const DraftSlotKey({
    required this.serverId,
    required this.userId,
    required this.groupId,
    required this.bookId,
    required this.slot,
  });

  final String serverId;
  final int userId;
  final int groupId;
  final int bookId;
  final DraftSlotKind slot;

  String toStorageKey() =>
      'fortune.v3.draft.$serverId.$userId.$groupId.$bookId.${slot.wireKey}';

  @override
  List<Object?> get props => <Object?>[
        serverId,
        userId,
        groupId,
        bookId,
        slot,
      ];
}

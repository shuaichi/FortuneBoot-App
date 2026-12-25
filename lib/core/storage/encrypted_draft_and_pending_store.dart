import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/crypto/aes_256_gcm_cipher.dart';
import 'package:fortuneboot/core/crypto/dual_part_payload_digest.dart';
import 'package:fortuneboot/core/network/fortune_api_client.dart';
import 'package:fortuneboot/core/platform/file_picker_port.dart';
import 'package:fortuneboot/core/storage/draft_keyring_store.dart';
import 'package:fortuneboot/core/storage/draft_slot_key.dart';
import 'package:fortuneboot/core/storage/legacy_storage_migrator.dart';
import 'package:meta/meta.dart';

/// 加密草稿或未决提交写盘后回读校验异常。
class EncryptedSlotPersistenceException implements Exception {
  const EncryptedSlotPersistenceException(this.message);

  final String message;

  @override
  String toString() => 'EncryptedSlotPersistenceException: $message';
}

/// 未决提交所属写管线枚举（普通流水 vs 报销借贷单据 V2 分录）。
enum PendingPipelineKind {
  normalBill('normalBill'),
  orderV2Entry('orderV2Entry');

  const PendingPipelineKind(this.wireCode);

  final String wireCode;

  static PendingPipelineKind fromWire(String? raw) {
    return raw == 'orderV2Entry'
        ? PendingPipelineKind.orderV2Entry
        : PendingPipelineKind.normalBill;
  }
}

/// 未决提交写操作动作种类枚举（新建 `ADD` vs 修改 `MODIFY`）。
enum PendingActionType {
  add('ADD'),
  modify('MODIFY');

  const PendingActionType(this.wireCode);

  final String wireCode;

  static PendingActionType fromWire(String? raw) {
    return raw == 'MODIFY' ? PendingActionType.modify : PendingActionType.add;
  }
}

/// 五元组双槽加密草稿解密后领域载荷（严禁包含任何原始票据图片/PDF 二进制字节或 Base64！）。
@immutable
class EncryptedDraftRecord extends Equatable {
  EncryptedDraftRecord({
    required this.slotKey,
    required Map<String, Object?> formStateJson,
    this.groupName = '',
    this.bookName = '',
    this.bookCurrency = 'CNY',
    this.omittedAttachmentCount = 0,
    this.savedAtText = '',
  }) : formStateJson = Map<String, Object?>.unmodifiable(formStateJson);

  factory EncryptedDraftRecord.fromPlainJson({
    required DraftSlotKey expectedSlotKey,
    required Map<String, Object?> json,
  }) {
    final Map<String, Object?> rawForm = _asEncMap(json['formStateJson']) ??
        const <String, Object?>{};
    _rejectRawAttachmentBytesInDraft(rawForm);
    return EncryptedDraftRecord(
      slotKey: expectedSlotKey,
      formStateJson: rawForm,
      groupName: json['groupName']?.toString() ?? '',
      bookName: json['bookName']?.toString() ?? '',
      bookCurrency: json['bookCurrency']?.toString() ?? 'CNY',
      omittedAttachmentCount:
          (json['omittedAttachmentCount'] as num?)?.toInt() ?? 0,
      savedAtText: json['savedAtText']?.toString() ?? '',
    );
  }

  final DraftSlotKey slotKey;
  final Map<String, Object?> formStateJson;
  final String groupName;
  final String bookName;
  final String bookCurrency;
  final int omittedAttachmentCount;
  final String savedAtText;

  Map<String, Object?> toPlainJson() {
    _rejectRawAttachmentBytesInDraft(formStateJson);
    return <String, Object?>{
      'bookCurrency': bookCurrency,
      'bookName': bookName,
      'canonicalFiveTuple': slotKey.canonicalFiveTuple,
      'formStateJson': formStateJson,
      'groupName': groupName,
      'omittedAttachmentCount': omittedAttachmentCount,
      'savedAtText': savedAtText,
    };
  }

  static void _rejectRawAttachmentBytesInDraft(Map<String, Object?> formMap) {
    const Set<String> forbiddenBinaryKeys = <String>{
      'fileData',
      'fileDataBase64',
      'rawFileBytes',
      'attachmentBytes',
      'filesBase64',
    };
    for (final String bad in forbiddenBinaryKeys) {
      if (formMap.containsKey(bad) && formMap[bad] != null) {
        throw const EncryptedSlotPersistenceException(
          '草稿箱安全红线拦截：严禁将原始票据图片或 PDF 二进制/Base64 字节写入草稿槽',
        );
      }
    }
  }

  @override
  List<Object?> get props => <Object?>[
        slotKey,
        formStateJson,
        groupName,
        bookName,
        bookCurrency,
        omittedAttachmentCount,
        savedAtText,
      ];
}

/// 提交前账本基线指纹快照（供旧 `< 1.8.2` 无幂等节点重连后对比新增候选流水）。
@immutable
class PendingPreSubmitBaseline extends Equatable {
  PendingPreSubmitBaseline({
    required this.billType,
    required this.signedAmountText,
    required this.title,
    this.accountId,
    this.toAccountId,
    this.preSubmitBookRevision,
    List<int> knownTopBillIds = const <int>[],
  }) : knownTopBillIds = List<int>.unmodifiable(knownTopBillIds);

  factory PendingPreSubmitBaseline.fromJson(Map<String, Object?> json) {
    final Object? rawIds = json['knownTopBillIds'];
    final List<int> ids = rawIds is Iterable
        ? rawIds
            .map((Object? e) => (e as num?)?.toInt() ?? int.tryParse('$e') ?? 0)
            .where((int v) => v > 0)
            .toList(growable: false)
        : const <int>[];
    return PendingPreSubmitBaseline(
      billType: (json['billType'] as num?)?.toInt() ?? 1,
      accountId: (json['accountId'] as num?)?.toInt(),
      toAccountId: (json['toAccountId'] as num?)?.toInt(),
      signedAmountText: json['signedAmountText']?.toString() ?? '0',
      title: json['title']?.toString() ?? '',
      preSubmitBookRevision: (json['preSubmitBookRevision'] as num?)?.toInt(),
      knownTopBillIds: ids,
    );
  }

  final int billType;
  final int? accountId;
  final int? toAccountId;
  final String signedAmountText;
  final String title;
  final int? preSubmitBookRevision;
  final List<int> knownTopBillIds;

  Map<String, Object?> toJson() => <String, Object?>{
        'accountId': accountId,
        'billType': billType,
        'knownTopBillIds': knownTopBillIds,
        'preSubmitBookRevision': preSubmitBookRevision,
        'signedAmountText': signedAmountText,
        'title': title,
        'toAccountId': toAccountId,
      };

  @override
  List<Object?> get props => <Object?>[
        billType,
        accountId,
        toAccountId,
        signedAmountText,
        title,
        preSubmitBookRevision,
        knownTopBillIds,
      ];
}

/// 弱网超时未决提交 Write-Ahead 持久化记录（对齐《卷 C-01 §7.3 图 7C / §8.4 图 8D》与 `M0-S7`）。
///
/// 整体经 `Aes256GcmCipher`（绑定五元组 `serverId::userId::groupId::bookId::pending` 为 `AAD`）加密落盘，
/// 单批受 `<= 18MB` 附件配额约束，一旦命中唯一清锁条件或确定性拒绝即刻物理擦除。
@immutable
class PendingSubmissionRecord extends Equatable {
  PendingSubmissionRecord({
    required this.slotKey,
    required this.pipeline,
    required this.actionType,
    required this.requestId,
    required this.digest,
    required Map<String, Object?> dataJson,
    required Map<String, Object?> formStateJson,
    required this.baseline,
    required this.bootId,
    required this.firstAttemptMonotonicMs,
    this.firstAttemptServerEpochSec,
    this.firstAttemptLocalWallEpochSec,
    this.editingBillId,
    this.orderId,
    this.expectedVersion,
    this.orderActionCode,
    this.bookCurrency = 'CNY',
    List<MultipartAttachmentPart> replayFiles =
        const <MultipartAttachmentPart>[],
  })  : dataJson = Map<String, Object?>.unmodifiable(dataJson),
        formStateJson = Map<String, Object?>.unmodifiable(formStateJson),
        replayFiles = List<MultipartAttachmentPart>.unmodifiable(replayFiles);

  factory PendingSubmissionRecord.fromPlainJson({
    required DraftSlotKey expectedSlotKey,
    required Map<String, Object?> json,
  }) {
    final Object? rawFiles = json['replayFiles'];
    final List<MultipartAttachmentPart> files = <MultipartAttachmentPart>[];
    if (rawFiles is Iterable) {
      for (final Object? item in rawFiles) {
        final Map<String, Object?>? fm = _asEncMap(item);
        if (fm == null) {
          continue;
        }
        final String b64 = fm['bytesBase64']?.toString() ?? '';
        files.add(
          MultipartAttachmentPart(
            fileName: fm['fileName']?.toString() ?? 'attachment.bin',
            mimeType:
                fm['mimeType']?.toString() ?? 'application/octet-stream',
            bytes: Uint8List.fromList(base64Decode(b64)),
          ),
        );
      }
    }

    return PendingSubmissionRecord(
      slotKey: expectedSlotKey,
      pipeline: PendingPipelineKind.fromWire(json['pipeline']?.toString()),
      actionType: PendingActionType.fromWire(json['actionType']?.toString()),
      editingBillId: (json['editingBillId'] as num?)?.toInt(),
      orderId: (json['orderId'] as num?)?.toInt(),
      expectedVersion: (json['expectedVersion'] as num?)?.toInt(),
      orderActionCode: json['orderActionCode']?.toString(),
      requestId: json['requestId']?.toString() ?? '',
      digest: DualPartPayloadDigest.fromJson(
        _asEncMap(json['digest']) ?? const <String, Object?>{},
      ),
      dataJson: _asEncMap(json['dataJson']) ?? const <String, Object?>{},
      formStateJson:
          _asEncMap(json['formStateJson']) ?? const <String, Object?>{},
      baseline: PendingPreSubmitBaseline.fromJson(
        _asEncMap(json['baseline']) ?? const <String, Object?>{},
      ),
      firstAttemptServerEpochSec:
          (json['firstAttemptServerEpochSec'] as num?)?.toInt(),
      firstAttemptLocalWallEpochSec:
          (json['firstAttemptLocalWallEpochSec'] as num?)?.toInt(),
      bootId: json['bootId']?.toString() ?? '',
      firstAttemptMonotonicMs:
          (json['firstAttemptMonotonicMs'] as num?)?.toInt() ?? 0,
      bookCurrency: json['bookCurrency']?.toString() ?? 'CNY',
      replayFiles: files,
    );
  }

  final DraftSlotKey slotKey;
  final PendingPipelineKind pipeline;
  final PendingActionType actionType;
  final int? editingBillId;
  final int? orderId;
  final int? expectedVersion;
  final String? orderActionCode;
  final String requestId;
  final DualPartPayloadDigest digest;
  final Map<String, Object?> dataJson;
  final Map<String, Object?> formStateJson;
  final PendingPreSubmitBaseline baseline;
  final int? firstAttemptServerEpochSec;
  final int? firstAttemptLocalWallEpochSec;
  final String bootId;
  final int firstAttemptMonotonicMs;
  final String bookCurrency;
  final List<MultipartAttachmentPart> replayFiles;

  Map<String, Object?> toPlainJson() {
    int totalFileBytes = 0;
    final List<Map<String, Object?>> serializedFiles = <Map<String, Object?>>[];
    for (final MultipartAttachmentPart part in replayFiles) {
      totalFileBytes += part.bytes.length;
      if (totalFileBytes >
          AttachmentConstraints.maxBatchTotalAttachmentBytes) {
        throw const EncryptedSlotPersistenceException(
          '未决提交暂存附件超出 18MB 单批原始字节配额上限',
        );
      }
      serializedFiles.add(<String, Object?>{
        'bytesBase64': base64Encode(part.bytes),
        'fileName': part.fileName,
        'mimeType': part.mimeType,
      });
    }

    return <String, Object?>{
      'actionType': actionType.wireCode,
      'baseline': baseline.toJson(),
      'bookCurrency': bookCurrency,
      'bootId': bootId,
      'canonicalFiveTuple': slotKey.canonicalFiveTuple,
      'dataJson': dataJson,
      'digest': digest.toJson(),
      'editingBillId': editingBillId,
      'expectedVersion': expectedVersion,
      'firstAttemptLocalWallEpochSec': firstAttemptLocalWallEpochSec,
      'firstAttemptMonotonicMs': firstAttemptMonotonicMs,
      'firstAttemptServerEpochSec': firstAttemptServerEpochSec,
      'formStateJson': formStateJson,
      'orderActionCode': orderActionCode,
      'orderId': orderId,
      'pipeline': pipeline.wireCode,
      'replayFiles': serializedFiles,
      'requestId': requestId,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        slotKey,
        pipeline,
        actionType,
        editingBillId,
        orderId,
        expectedVersion,
        orderActionCode,
        requestId,
        digest,
        baseline,
        firstAttemptServerEpochSec,
        bootId,
        firstAttemptMonotonicMs,
        bookCurrency,
      ];
}

/// 五元组隔离 `AES-256-GCM` 双槽草稿箱与弱网未决提交持久化仓库（对齐《卷 C-01 §7.3 / §8.2 / §8.4》）。
///
/// - 所有槽位及跨账本索引全部采用 `DraftKeyringStore` 硬件主密钥 + `Aes256GcmCipher` 加密；
/// - 每次写入强制执行即时解密回读比对；
/// - 每次读取均强制以目标 `DraftSlotKey.aadBytes` 作为 `AAD` 解密，跨槽/跨账本挪用密文 100% 抛 [CipherAuthenticationFailedException]。
class EncryptedDraftAndPendingStore {
  EncryptedDraftAndPendingStore({
    required LegacyPreferencesDriver preferencesDriver,
    required DraftKeyringStore keyringStore,
    Aes256GcmCipher cipher = const Aes256GcmCipher(),
  })  : _prefs = preferencesDriver,
        _keyring = keyringStore,
        _cipher = cipher;

  final LegacyPreferencesDriver _prefs;
  final DraftKeyringStore _keyring;
  final Aes256GcmCipher _cipher;

  static String _indexStorageKey({
    required String serverId,
    required int userId,
  }) =>
      'fortune.v3.enc_slot_index::${serverId.trim()}::$userId';

  static Uint8List _indexAadBytes({
    required String serverId,
    required int userId,
  }) =>
      Uint8List.fromList(
        utf8.encode('${serverId.trim()}::$userId::slot_index_v1'),
      );

  /// 加密保存双槽草稿（`create` 或 `edit`）并强制即时解密回读校验。
  Future<void> saveDraftAndVerifyReadback(EncryptedDraftRecord record) async {
    if (!record.slotKey.slot.isDraftSlot) {
      throw ArgumentError('saveDraftAndVerifyReadback 仅接受 create 或 edit 草稿槽');
    }
    final Uint8List dek = await _keyring.getOrCreateMasterDek(
      serverOriginKey: record.slotKey.normalizedServerId,
      userId: record.slotKey.userId,
    );
    final String plaintext = jsonEncode(record.toPlainJson());
    final String envelope = _cipher.encryptUtf8(
      key32: dek,
      plaintext: plaintext,
      aad: record.slotKey.aadBytes,
    );
    final String storageKey = record.slotKey.toStorageKey();
    await _prefs.writeString(storageKey, envelope);

    final String? rawReadBack = await _prefs.readString(storageKey);
    if (rawReadBack == null) {
      throw const EncryptedSlotPersistenceException('加密草稿写入后回读为空');
    }
    final String decryptedReadBack = _cipher.decryptUtf8(
      key32: dek,
      envelopeJson: rawReadBack,
      aad: record.slotKey.aadBytes,
    );
    if (decryptedReadBack != plaintext) {
      throw const EncryptedSlotPersistenceException('加密草稿写入后解密回读不一致');
    }
    await _registerSlotInEncryptedIndex(record.slotKey, dek: dek);
  }

  /// 按指定五元组 `slotKey` 读取并验证 `AAD` 解密草稿（跨槽篡改直接向上抛 [CipherAuthenticationFailedException]）。
  Future<EncryptedDraftRecord?> readDraft(DraftSlotKey slotKey) async {
    if (!slotKey.slot.isDraftSlot) {
      throw ArgumentError('readDraft 仅接受 create 或 edit 草稿槽');
    }
    final String? envelope = await _prefs.readString(slotKey.toStorageKey());
    if (envelope == null || envelope.trim().isEmpty) {
      return null;
    }
    final Uint8List dek = await _keyring.getOrCreateMasterDek(
      serverOriginKey: slotKey.normalizedServerId,
      userId: slotKey.userId,
    );
    final String plainText = _cipher.decryptUtf8(
      key32: dek,
      envelopeJson: envelope,
      aad: slotKey.aadBytes,
    );
    final Object? decoded = jsonDecode(plainText);
    final Map<String, Object?>? map = _asEncMap(decoded);
    if (map == null) {
      throw const CipherAuthenticationFailedException('草稿解密载荷非合法 JSON 对象');
    }
    return EncryptedDraftRecord.fromPlainJson(
      expectedSlotKey: slotKey,
      json: map,
    );
  }

  /// 物理删除指定五元组草稿槽并回读确认全空。
  Future<void> deleteDraft(DraftSlotKey slotKey) async {
    await _prefs.remove(slotKey.toStorageKey());
    final String? remain = await _prefs.readString(slotKey.toStorageKey());
    if (remain != null) {
      throw const EncryptedSlotPersistenceException('草稿槽物理删除后回读仍非空');
    }
    await _unregisterSlotFromEncryptedIndex(slotKey);
  }

  /// 列举当前 `(serverId, userId)` 在全部 `(groupId, bookId)` 账本下的所有待办加密草稿。
  Future<List<EncryptedDraftRecord>> listAllDraftsForUser({
    required String serverId,
    required int userId,
  }) async {
    final List<DraftSlotKey> indexedKeys = await _readEncryptedIndex(
      serverId: serverId,
      userId: userId,
    );
    final List<EncryptedDraftRecord> results = <EncryptedDraftRecord>[];
    for (final DraftSlotKey key in indexedKeys) {
      if (!key.slot.isDraftSlot) {
        continue;
      }
      try {
        final EncryptedDraftRecord? record = await readDraft(key);
        if (record != null) {
          results.add(record);
        }
      } on CipherAuthenticationFailedException {
        // 单个损坏或跨槽篡改槽不拖垮其他合法账本草稿列举。
        continue;
      }
    }
    return List<EncryptedDraftRecord>.unmodifiable(results);
  }

  /// Write-Ahead 加密持久化未决提交锁（`pending` 槽）并即时解密回读确认。
  Future<void> savePendingSubmissionAndVerifyReadback(
    PendingSubmissionRecord record,
  ) async {
    if (record.slotKey.slot != DraftSlotKind.pending) {
      throw ArgumentError(
        'PendingSubmissionRecord 必须绑定 DraftSlotKind.pending 槽位',
      );
    }
    final Uint8List dek = await _keyring.getOrCreateMasterDek(
      serverOriginKey: record.slotKey.normalizedServerId,
      userId: record.slotKey.userId,
    );
    final String plaintext = jsonEncode(record.toPlainJson());
    final String envelope = _cipher.encryptUtf8(
      key32: dek,
      plaintext: plaintext,
      aad: record.slotKey.aadBytes,
    );
    final String storageKey = record.slotKey.toStorageKey();
    await _prefs.writeString(storageKey, envelope);

    final String? rawReadBack = await _prefs.readString(storageKey);
    if (rawReadBack == null) {
      throw const EncryptedSlotPersistenceException('未决提交记录写入后回读为空');
    }
    final String decryptedReadBack = _cipher.decryptUtf8(
      key32: dek,
      envelopeJson: rawReadBack,
      aad: record.slotKey.aadBytes,
    );
    if (decryptedReadBack != plaintext) {
      throw const EncryptedSlotPersistenceException('未决提交记录写入后解密回读不一致');
    }
    await _registerSlotInEncryptedIndex(record.slotKey, dek: dek);
  }

  /// 读取并校验五元组 `pending` `AAD` 解密未决提交锁记录。
  Future<PendingSubmissionRecord?> readPendingSubmission({
    required String serverId,
    required int userId,
    required int groupId,
    required int bookId,
  }) async {
    final DraftSlotKey key = DraftSlotKey(
      serverId: serverId,
      userId: userId,
      groupId: groupId,
      bookId: bookId,
      slot: DraftSlotKind.pending,
    );
    final String? envelope = await _prefs.readString(key.toStorageKey());
    if (envelope == null || envelope.trim().isEmpty) {
      return null;
    }
    final Uint8List dek = await _keyring.getOrCreateMasterDek(
      serverOriginKey: key.normalizedServerId,
      userId: key.userId,
    );
    final String plainText = _cipher.decryptUtf8(
      key32: dek,
      envelopeJson: envelope,
      aad: key.aadBytes,
    );
    final Map<String, Object?>? map = _asEncMap(jsonDecode(plainText));
    if (map == null) {
      throw const CipherAuthenticationFailedException('未决提交解密载荷非合法 JSON 对象');
    }
    return PendingSubmissionRecord.fromPlainJson(
      expectedSlotKey: key,
      json: map,
    );
  }

  /// 物理擦除指定账本的 `PendingSubmissionRecord`（清锁即彻底销毁暂存附件与载荷密文）。
  Future<void> clearPendingSubmission({
    required String serverId,
    required int userId,
    required int groupId,
    required int bookId,
  }) async {
    final DraftSlotKey key = DraftSlotKey(
      serverId: serverId,
      userId: userId,
      groupId: groupId,
      bookId: bookId,
      slot: DraftSlotKind.pending,
    );
    await _prefs.remove(key.toStorageKey());
    final String? remain = await _prefs.readString(key.toStorageKey());
    if (remain != null) {
      throw const EncryptedSlotPersistenceException('未决提交锁清理后回读仍非空');
    }
    await _unregisterSlotFromEncryptedIndex(key);
  }

  /// 列举当前 `(serverId, userId)` 跨全部账本现存的未决提交锁记录。
  Future<List<PendingSubmissionRecord>> listAllPendingSubmissionsForUser({
    required String serverId,
    required int userId,
  }) async {
    final List<DraftSlotKey> indexedKeys = await _readEncryptedIndex(
      serverId: serverId,
      userId: userId,
    );
    final List<PendingSubmissionRecord> records = <PendingSubmissionRecord>[];
    for (final DraftSlotKey key in indexedKeys) {
      if (key.slot != DraftSlotKind.pending) {
        continue;
      }
      try {
        final PendingSubmissionRecord? rec = await readPendingSubmission(
          serverId: key.normalizedServerId,
          userId: key.userId,
          groupId: key.groupId,
          bookId: key.bookId,
        );
        if (rec != null) {
          records.add(rec);
        }
      } on CipherAuthenticationFailedException {
        continue;
      }
    }
    return List<PendingSubmissionRecord>.unmodifiable(records);
  }

  /// 原子销毁指定 `(serverId, userId)` 的全部草稿密文、未决提交密文、加密索引及硬件主密钥 DEK（对齐图 7E 自助注销擦除）。
  Future<void> wipeAllForUserScope({
    required String serverId,
    required int userId,
  }) async {
    List<DraftSlotKey> indexed = const <DraftSlotKey>[];
    try {
      indexed = await _readEncryptedIndex(serverId: serverId, userId: userId);
    } on Object {
      indexed = const <DraftSlotKey>[];
    }
    for (final DraftSlotKey key in indexed) {
      await _prefs.remove(key.toStorageKey());
    }
    await _prefs.remove(_indexStorageKey(serverId: serverId, userId: userId));
    await _keyring.destroyKeysForUserScope(
      serverOriginKey: serverId,
      userId: userId,
    );
  }

  Future<List<DraftSlotKey>> _readEncryptedIndex({
    required String serverId,
    required int userId,
  }) async {
    final String cleanServer = serverId.trim();
    if (cleanServer.isEmpty || userId <= 0) {
      return const <DraftSlotKey>[];
    }
    final String? envelope = await _prefs.readString(
      _indexStorageKey(serverId: cleanServer, userId: userId),
    );
    if (envelope == null || envelope.trim().isEmpty) {
      return const <DraftSlotKey>[];
    }
    final bool hasKey = await _keyring.hasMasterDek(
      serverOriginKey: cleanServer,
      userId: userId,
    );
    if (!hasKey) {
      return const <DraftSlotKey>[];
    }
    final Uint8List dek = await _keyring.getOrCreateMasterDek(
      serverOriginKey: cleanServer,
      userId: userId,
    );
    final String plain = _cipher.decryptUtf8(
      key32: dek,
      envelopeJson: envelope,
      aad: _indexAadBytes(serverId: cleanServer, userId: userId),
    );
    final Object? decoded = jsonDecode(plain);
    if (decoded is! Iterable) {
      return const <DraftSlotKey>[];
    }
    final List<DraftSlotKey> keys = <DraftSlotKey>[];
    for (final Object? raw in decoded) {
      if (raw is String) {
        final DraftSlotKey? parsed = DraftSlotKey.tryParseCanonical(raw);
        if (parsed != null &&
            parsed.normalizedServerId == cleanServer &&
            parsed.userId == userId) {
          keys.add(parsed);
        }
      }
    }
    return keys;
  }

  Future<void> _registerSlotInEncryptedIndex(
    DraftSlotKey key, {
    required Uint8List dek,
  }) async {
    List<DraftSlotKey> current = const <DraftSlotKey>[];
    try {
      current = await _readEncryptedIndex(
        serverId: key.normalizedServerId,
        userId: key.userId,
      );
    } on CipherAuthenticationFailedException {
      current = const <DraftSlotKey>[];
    }
    if (current.contains(key)) {
      return;
    }
    final List<String> updated = <String>[
      for (final DraftSlotKey item in current) item.canonicalFiveTuple,
      key.canonicalFiveTuple,
    ];
    final String envelope = _cipher.encryptUtf8(
      key32: dek,
      plaintext: jsonEncode(updated),
      aad: _indexAadBytes(
        serverId: key.normalizedServerId,
        userId: key.userId,
      ),
    );
    await _prefs.writeString(
      _indexStorageKey(
        serverId: key.normalizedServerId,
        userId: key.userId,
      ),
      envelope,
    );
  }

  Future<void> _unregisterSlotFromEncryptedIndex(DraftSlotKey key) async {
    final bool hasKey = await _keyring.hasMasterDek(
      serverOriginKey: key.normalizedServerId,
      userId: key.userId,
    );
    if (!hasKey) {
      return;
    }
    List<DraftSlotKey> current = const <DraftSlotKey>[];
    try {
      current = await _readEncryptedIndex(
        serverId: key.normalizedServerId,
        userId: key.userId,
      );
    } on CipherAuthenticationFailedException {
      return;
    }
    final List<DraftSlotKey> filtered =
        current.where((DraftSlotKey k) => k != key).toList(growable: false);
    if (filtered.isEmpty) {
      await _prefs.remove(
        _indexStorageKey(
          serverId: key.normalizedServerId,
          userId: key.userId,
        ),
      );
      return;
    }
    final Uint8List dek = await _keyring.getOrCreateMasterDek(
      serverOriginKey: key.normalizedServerId,
      userId: key.userId,
    );
    final String envelope = _cipher.encryptUtf8(
      key32: dek,
      plaintext: jsonEncode(
        filtered.map((DraftSlotKey e) => e.canonicalFiveTuple).toList(),
      ),
      aad: _indexAadBytes(
        serverId: key.normalizedServerId,
        userId: key.userId,
      ),
    );
    await _prefs.writeString(
      _indexStorageKey(
        serverId: key.normalizedServerId,
        userId: key.userId,
      ),
      envelope,
    );
  }
}

Map<String, Object?>? _asEncMap(Object? raw) {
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

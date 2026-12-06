import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../api/errors.dart';
import '../crypto/aead.dart';
import '../crypto/bytes.dart';
import '../crypto/item_cipher.dart';
import '../models/entities.dart';
import '../portable/portable_codec.dart';
import '../storage/database.dart';
import '../storage/item_repository.dart';
import '../api/token_store.dart';
import 'sync_api.dart';
import 'wire.dart';

/// 同步引擎阻塞类故障（协议级，需人工介入）。
class SyncBlockedException implements Exception {
  final String code;
  final String message;

  const SyncBlockedException(this.code, this.message);

  @override
  String toString() => 'SyncBlockedException($code): $message';
}

enum SyncPhase { waiting, initial, syncing, complete, failed }

class SyncProgress {
  const SyncProgress(this.phase, {this.lastSuccess});

  final SyncPhase phase;
  final DateTime? lastSuccess;
}

class SyncSetupPreview {
  SyncSetupPreview._({
    required this._userId,
    required this._generation,
    required this._snapshot,
    required this._offlineItems,
    required this.accountCount,
    required this.overlapCount,
  });

  final int _userId;
  final int _generation;
  final _SyncSnapshot _snapshot;
  final List<LocalItem> _offlineItems;
  final int accountCount;
  final int overlapCount;
  int get offlineCount => _offlineItems.length + overlapCount;
  int get cloudCount => _snapshot.rows.where((row) => !row.wire.deleted).length;
}

typedef _SyncSnapshot = ({int cursor, int epoch, List<_ShadowCandidate> rows});

/// 同步引擎：串行 Owner + cycle 状态机（移植桌面 sync/service.ts + repository.ts 的关键不变量）。
///
/// 不变量：
/// - 同一时刻至多一个冻结请求；
/// - 冻结请求只能以逐字节相同正文重发（404 REQUEST_NOT_FOUND 之后）；
/// - ack 校验 seq/epoch 算术与每个条目字段；
/// - 游标推进、解密结果与业务行应用在同一个本地事务中完成；
/// - pull 不清空 outbox；冲突以 shadow/内容比较产生。
class SyncEngine {
  final AppDatabase db;
  final ItemRepository repo;
  final SyncApi api;
  final SessionStore session;
  final bool localOnly;

  static const Uuid _uuid = Uuid();

  final progress = ValueNotifier(const SyncProgress(SyncPhase.waiting));
  Future<void>? _running;
  Future<void>? _setupWork;
  bool _pending = false;
  bool _paused = false;
  Timer? _pollTimer;

  SyncEngine({
    required this.db,
    required this.repo,
    required this.api,
    required this.session,
    this.localOnly = false,
  });

  // ------------------------------------------------------------ 触发

  /// 请求一次同步（串行执行；进行中则记为待处理）。
  Future<void> wake() async {
    if (_paused || localOnly || _setupWork != null) return;
    final running = _running;
    if (running != null) {
      _pending = true;
      return running;
    }
    return _running = _drain().whenComplete(() => _running = null);
  }

  Future<void> _drain() async {
    try {
      do {
        _pending = false;
        await _cycle();
      } while (_pending && !_paused);
    } catch (_) {
      _setPhase(SyncPhase.failed);
      rethrow;
    }
  }

  void _setPhase(SyncPhase phase) {
    progress.value = SyncProgress(
      phase,
      lastSuccess: progress.value.lastSuccess,
    );
  }

  void resume() => _paused = false;

  Future<void> pause() async {
    _paused = true;
    await _setupWork;
    final running = _running;
    if (running != null) {
      try {
        await running;
      } catch (error) {
        debugPrint('[sync] 停止前同步结束: ${error.runtimeType}');
      }
    }
    progress.value = const SyncProgress(SyncPhase.waiting);
  }

  /// 启动周期兜底轮询（SSE 不可用时的保障）。
  void startPeriodicPolling({Duration interval = const Duration(seconds: 60)}) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(interval, (_) => unawaited(wakeInBackground()));
  }

  void stopPeriodicPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> wakeInBackground() async {
    try {
      await wake();
    } on SyncBlockedException catch (e) {
      // 阻塞类故障等待用户处理，不反复重试。
      debugPrint('[sync] 同步阻塞: ${e.code} ${e.message}');
    } catch (e) {
      // 网络等暂时性错误：下个周期再试。
      debugPrint('[sync] 周期同步失败（下个周期重试）: $e');
    }
  }

  // ------------------------------------------------------------ 主流程

  Future<SyncSetupPreview> previewSetup({required ItemRepository offline}) =>
      _runSetup(() async {
        final dek = await session.dek();
        final userId = await session.userId();
        if (dek == null || userId == null) {
          throw const SyncBlockedException('ACCOUNT_REQUIRED', '请重新登录账号');
        }
        final (meta, account, outbox) = await db.transaction(
          () async => (
            await db.ensureMeta(),
            await repo.listSyncItems(),
            await db.select(db.syncOutboxRows).get(),
          ),
        );
        if (meta.initialized) {
          throw const SyncBlockedException('SETUP_COMPLETE', '此账号已开启同步');
        }
        final accountIds = {
          for (final item in account) (item.type.wire, item.id),
          for (final queued in outbox) (queued.itemType, queued.itemId),
        };
        final offlineItems = await offline.listSyncItems();
        final additions = offlineItems
            .where((item) => !accountIds.contains((item.type.wire, item.id)))
            .toList();
        final caps = await api.capabilities();
        if (!caps.keysReady) {
          throw const SyncBlockedException('KEY_NOT_FOUND', '云端加密密钥尚未就绪');
        }
        await api.registerDevice(meta.deviceId);
        final snapshot = await _readSnapshot(dek: dek, userId: userId);
        return SyncSetupPreview._(
          userId: userId,
          generation: meta.generation,
          snapshot: snapshot,
          offlineItems: additions,
          accountCount: account.length,
          overlapCount: offlineItems.length - additions.length,
        );
      });

  Future<void> confirmSetup(
    SyncSetupPreview preview, {
    required bool includeOffline,
  }) => _runSetup(() async {
    final userId = await session.userId();
    final snapshot = preview._snapshot;
    final head = await api.capabilities();
    if (userId != preview._userId ||
        head.seq != snapshot.cursor ||
        head.epoch != snapshot.epoch) {
      throw const SyncBlockedException('PREVIEW_CHANGED', '云端或账号已变化，请重新预览');
    }
    _setPhase(SyncPhase.initial);
    try {
      await db.transaction(() async {
        final meta = await db.ensureMeta();
        if (meta.initialized || meta.generation != preview._generation) {
          throw const SyncBlockedException(
            'PREVIEW_CHANGED',
            '账号本地数据已变化，请重新预览',
          );
        }
        if (includeOffline) {
          for (final item in preview._offlineItems) {
            await queueLocalEdit(
              type: item.type,
              itemId: item.id,
              entity: item.entity,
            );
          }
        }
        for (final row in snapshot.rows) {
          await _applyRemoteRow(row);
        }
        await _recordSnapshot(snapshot);
      });
    } finally {
      _setPhase(SyncPhase.waiting);
    }
  });

  Future<T> _runSetup<T>(Future<T> Function() action) async {
    if (_paused || localOnly || _setupWork != null) {
      throw const SyncBlockedException('SETUP_UNAVAILABLE', '当前无法设置云同步');
    }
    final done = Completer<void>();
    _setupWork = done.future;
    try {
      return await action();
    } finally {
      _setupWork = null;
      done.complete();
    }
  }

  Future<void> _cycle() async {
    final dek = await session.dek();
    final userId = await session.userId();
    if (dek == null || userId == null) return; // 无会话，不工作。
    final current = await db.ensureMeta();
    if (!current.initialized) return; // 首次接入由用户确认。
    final successKey = 'sync.last_success.$userId';
    final previous =
        progress.value.lastSuccess ??
        DateTime.tryParse(await session.store.read(successKey) ?? '');
    progress.value = SyncProgress(SyncPhase.syncing, lastSuccess: previous);

    // 1. 先恢复冻结请求（提交结果未知时按 requestId 查询）。
    final frozen = await _loadFrozen();
    if (frozen != null) {
      final resolved = await _resolveFrozen(frozen, dek: dek, userId: userId);
      if (!resolved) {
        _setPhase(SyncPhase.failed);
        return;
      }
    }

    // 2. 协议状态与设备登记。
    final caps = await api.capabilities();
    if (caps.epoch != current.epoch) {
      // 云端已被整体替换：重新快照，保留本地未上传改动。
      await _pullSnapshot(dek: dek, userId: userId);
    } else {
      final pulled = await _pullChanges(dek: dek, userId: userId);
      final refreshed = await db.ensureMeta();
      if (pulled &&
          !await _draftAndPush(dek: dek, userId: userId, meta: refreshed)) {
        _setPhase(SyncPhase.failed);
        return;
      }
    }
    final now = DateTime.now().toUtc();
    await session.store.write(successKey, now.toIso8601String());
    progress.value = SyncProgress(SyncPhase.complete, lastSuccess: now);
  }

  // ---------------------------------------------------- 冻结请求恢复

  Future<SyncFrozenRow?> _loadFrozen() async {
    return (db.select(db.syncFrozenRows)..where((t) => t.id.equals(0))).getSingleOrNull();
  }

  /// 返回 false 表示本周期应中止（网络失败或阻塞）。
  Future<bool> _resolveFrozen(SyncFrozenRow frozen, {required List<int> dek, required int userId}) async {
    final body = jsonDecode(frozen.body) as Map<String, dynamic>;
    try {
      final ack = await api.requestResult(frozen.requestId);
      if (ack != null) {
        _validateAck(frozen, ack);
        await _commitAck(frozen, ack, dek: dek, userId: userId);
        return true;
      }
      // 404 REQUEST_NOT_FOUND：服务端未收到，逐字节重发冻结正文。
      final resent = await api.push(body);
      _validateAck(frozen, resent);
      await _commitAck(frozen, resent, dek: dek, userId: userId);
      return true;
    } on ApiError catch (e) {
      if (e.code == 'REQUEST_REUSED') {
        throw SyncBlockedException(e.code, '请求标识冲突，请重新安装或联系支持');
      }
      if (e.code == 'ITEM_CONFLICT' || e.code == 'WATERMARK_CHANGED' || e.code == 'EPOCH_CHANGED') {
        await _thaw(frozen);
        return true;
      }
      if (e.code == 'NETWORK' || e.isRetryable) {
        // 提交结果未知：保留冻结请求，网络恢复后按 requestId 查询。
        return false;
      }
      // 永久性校验错误：丢弃冻结请求，保留 outbox 待重建。
      await _thaw(frozen);
      return true;
    }
  }

  Future<void> _thaw(SyncFrozenRow frozen) async {
    await (db.delete(db.syncFrozenRows)..where((t) => t.id.equals(0))).go();
  }

  // ---------------------------------------------------- 快照拉取

  Future<void> _pullSnapshot({
    required List<int> dek,
    required int userId,
  }) async {
    final snapshot = await _readSnapshot(dek: dek, userId: userId);
    await db.transaction(() async {
      for (final row in snapshot.rows) {
        await _applyRowToBusiness(row.wire, row.portableJson, repo);
        await _upsertShadow(
          row.wire,
          row.portableJson,
          row.epoch,
          generation: 0,
        );
      }
      await _recordSnapshot(snapshot);
    });
  }

  Future<_SyncSnapshot> _readSnapshot({
    required List<int> dek,
    required int userId,
  }) async {
    final snapshot = await api.createSnapshot();
    if (snapshot.count < 0 || snapshot.count > 200000) {
      throw const SyncBlockedException('SYNC_LIMIT', '云端快照条目数量超限');
    }
    final rows = <_ShadowCandidate>[];
    final seen = <(ItemType, String)>{};
    var offset = 0;
    var payloadSize = 0;
    while (true) {
      final page = await api.snapshotPage(snapshot.snapshotId, offset);
      if (page.offset != offset + page.items.length ||
          page.offset > snapshot.count ||
          page.hasMore != (page.offset < snapshot.count) ||
          (page.hasMore && page.items.isEmpty)) {
        throw const SyncBlockedException('SYNC_PROTOCOL', '云端快照分页无效');
      }
      for (final wire in page.items) {
        if (!seen.add((wire.itemType, wire.itemId)) ||
            (wire.epoch ?? snapshot.epoch) > snapshot.epoch) {
          throw const SyncBlockedException('SYNC_PROTOCOL', '云端快照条目重复或代次无效');
        }
        payloadSize += wire.payload.length;
        if (payloadSize > 50 * 1024 * 1024) {
          throw const SyncBlockedException('SYNC_LIMIT', '云端快照超过 50 MiB');
        }
        final portableJson = await _decryptWire(wire,
            dek: dek, userId: userId, defaultEpoch: snapshot.epoch);
        rows.add(_ShadowCandidate(wire: wire, portableJson: portableJson, epoch: wire.epoch ?? snapshot.epoch));
      }
      if (!page.hasMore) break;
      offset = page.offset;
    }
    return (cursor: snapshot.seq, epoch: snapshot.epoch, rows: rows);
  }

  Future<int> _recordSnapshot(_SyncSnapshot snapshot) =>
      (db.update(db.syncMetaRows)..where((t) => t.id.equals(0))).write(
        SyncMetaRowsCompanion(
          cursor: Value(snapshot.cursor),
          epoch: Value(snapshot.epoch),
          initialized: const Value(true),
        ),
      );

  // ---------------------------------------------------- 增量拉取

  /// 返回 false 表示已应用全量快照，本周期暂不推送。
  Future<bool> _pullChanges({
    required List<int> dek,
    required int userId,
  }) async {
    final meta = await db.ensureMeta();
    try {
      var after = meta.cursor;
      int? until;
      var pages = 0;
      while (true) {
        final page = await api.changes(after: after, until: until ?? 0);
        final fixedUntil = until ?? page.until;
        until = fixedUntil;
        for (final batch in page.batches) {
          if (batch.seq != after + 1) {
            throw const SyncBlockedException('SYNC_PROTOCOL', '增量序号不连续');
          }
          if (batch.epoch != meta.epoch) {
            // 云端被整体替换：重新快照。
            await _pullSnapshot(dek: dek, userId: userId);
            return false;
          }
          await _applyBatch(batch, dek: dek, userId: userId);
          after = batch.seq;
        }
        if (!page.hasMore || after >= fixedUntil) break;
        if (++pages > 10000) {
          throw const SyncBlockedException('CHANGES_LOOP', '增量分页异常');
        }
      }
      return true;
    } on ApiError catch (e) {
      if (e.code == 'CURSOR_EXPIRED') {
        // 增量已清理：获取全量快照，不猜测缺失序号。
        await _pullSnapshot(dek: dek, userId: userId);
        return false;
      }
      rethrow;
    }
  }

  Future<void> _applyBatch(ChangeBatch batch, {required List<int> dek, required int userId}) async {
    // 批内按依赖顺序应用：groups → vaults → profiles → snippets。
    final ordered = [...batch.items]..sort((a, b) => _typeRank(a.itemType).compareTo(_typeRank(b.itemType)));
    final decrypted = <_ShadowCandidate>[];
    for (final wire in ordered) {
      final portableJson = await _decryptWire(wire, dek: dek, userId: userId, defaultEpoch: batch.epoch);
      decrypted.add(_ShadowCandidate(
        wire: wire,
        portableJson: portableJson,
        epoch: wire.epoch ?? batch.epoch,
      ));
    }
    await db.transaction(() async {
      for (final row in decrypted) {
        await _applyRemoteRow(row);
      }
      await (db.update(db.syncMetaRows)..where((t) => t.id.equals(0))).write(
        SyncMetaRowsCompanion(cursor: Value(batch.seq)),
      );
    });
  }

  /// 应用远端行：幂等校验、rebase、冲突识别。
  Future<void> _applyRemoteRow(_ShadowCandidate row) async {
    final identityType = row.wire.itemType;
    final identityId = row.wire.itemId;

    // 幂等：同 revision 同内容重复应用直接跳过。
    final existing = await (db.select(db.syncShadowRows)
          ..where((t) => t.itemType.equals(identityType.wire) & t.itemId.equals(identityId)))
        .getSingleOrNull();
    if (existing != null) {
      if (row.wire.revision < existing.revision) return; // 过期行。
      if (row.wire.revision == existing.revision) {
        if (existing.portableJson == row.portableJson) return;
        throw const SyncBlockedException('SYNC_PROTOCOL', '同版本内容不一致');
      }
    }

    // rebase：本地排队内容与远端一致 → 清 outbox，不制造冲突。
    if (row.portableJson == 'null') {
      // 远端删除 vs 本机排队删除：结果一致（幂等），清掉本机墓碑即可。
      // （墓碑 portableJson 恒为 'null'，无法走内容比对，需单独处理。）
      await (db.delete(db.syncOutboxRows)
            ..where((t) =>
                t.itemType.equals(identityType.wire) &
                t.itemId.equals(identityId) &
                t.portableJson.equals('null')))
          .go();
    } else {
      final queued = await (db.select(db.syncOutboxRows)
            ..where((t) => t.itemType.equals(identityType.wire) & t.itemId.equals(identityId)))
          .get();
      for (final entry in queued) {
        if (_contentEquals(entry.portableJson, row.portableJson)) {
          await (db.delete(db.syncOutboxRows)..where((t) => t.sequence.equals(entry.sequence))).go();
        }
      }
    }

    // 剩余排队内容与远端不同 → 记录条目冲突（远端先行生效，本地保留待用户裁决）。
    final remaining = await (db.select(db.syncOutboxRows)
          ..where((t) => t.itemType.equals(identityType.wire) & t.itemId.equals(identityId)))
        .get();
    if (remaining.isNotEmpty) {
      final latestLocal = remaining.reduce((a, b) => a.sequence > b.sequence ? a : b);
      await db.into(db.syncConflictRows).insertOnConflictUpdate(
            SyncConflictRowsCompanion.insert(
              itemType: identityType.wire,
              itemId: identityId,
              kind: 'item',
              remotePortableJson: Value(row.portableJson),
              remoteRevision: Value(row.wire.revision),
              remoteEpoch: Value(row.epoch),
              localPortableJson: Value(latestLocal.portableJson),
              detectedAt: DateTime.now(),
            ),
          );
    }

    // 业务行应用 + shadow 更新。
    await _applyRowToBusiness(row.wire, row.portableJson, repo);
    await _upsertShadow(row.wire, row.portableJson, row.epoch, generation: row.wire.generation ?? 0);
  }

  // ---------------------------------------------------- 起草与提交

  Future<bool> _draftAndPush({
    required List<int> dek,
    required int userId,
    required SyncMetaRow meta,
  }) async {
    final entries = await db.select(db.syncOutboxRows).get();
    if (entries.isEmpty) return true;

    // 每身份取最新修订。
    final latest = <String, SyncOutboxRow>{};
    for (final e in entries) {
      final key = '${e.itemType}:${e.itemId}';
      final cur = latest[key];
      if (cur == null || e.sequence > cur.sequence) latest[key] = e;
    }

    // 冲突及依赖排除。
    final conflicts = await db.select(db.syncConflictRows).get();
    final blocked = <String>{};
    for (final c in conflicts) {
      blocked.add('${c.itemType}:${c.itemId}');
    }
    final candidates = <SyncOutboxRow>[];
    for (final entry in latest.values) {
      if (blocked.contains('${entry.itemType}:${entry.itemId}')) continue;
      // 被排除条目的依赖项也暂缓，避免引用悬空。
      final type = ItemType.fromWire(entry.itemType);
      final entity = entry.deleted ? null : repo.decodePortable(type, entry.itemId, entry.portableJson);
      if (_dependsOnBlocked(type, entity, blocked)) continue;
      candidates.add(entry);
    }
    if (candidates.isEmpty) return true;
    candidates.sort((a, b) => a.revision.compareTo(b.revision));

    final userIdValue = await session.userId();
    if (userIdValue == null) return false;
    final items = <WireItem>[];
    for (final entry in candidates) {
      final type = ItemType.fromWire(entry.itemType);
      final payload = await ItemCipher.seal(
        dek: dek,
        userId: userIdValue,
        itemType: type,
        itemId: entry.itemId,
        revision: entry.revision,
        epoch: meta.epoch,
        deleted: entry.deleted,
        plain: utf8Bytes(entry.portableJson),
      );
      final shadow = await (db.select(db.syncShadowRows)
            ..where((t) => t.itemType.equals(entry.itemType) & t.itemId.equals(entry.itemId)))
          .getSingleOrNull();
      items.add(WireItem(
        itemType: type,
        itemId: entry.itemId,
        revision: entry.revision,
        baseRevision: shadow?.revision ?? 0,
        generation: entry.generation,
        deleted: entry.deleted,
        payload: payload,
        epoch: null,
      ));
    }
    if (items.length > 10000) {
      throw const SyncBlockedException('ITEM_LIMIT', '单批条目数超限');
    }

    final frozen = FrozenPushBody(
      requestId: _uuid.v4(),
      deviceId: meta.deviceId,
      epoch: meta.epoch,
      expectedSeq: meta.cursor,
      replace: false,
      items: items,
    );
    final bodyJson = frozen.encoded();
    await db.into(db.syncFrozenRows).insert(SyncFrozenRowsCompanion.insert(
          id: const Value(0),
          requestId: frozen.requestId,
          body: bodyJson,
          expectedSeq: frozen.expectedSeq,
          epoch: frozen.epoch,
          replace: frozen.replace,
          // 冻结条目完整快照：ack 校验逐字段比对。
          coveredJson: jsonEncode([for (final i in items) i.toAckJson()]),
        ));

    try {
      final ack = await api.push(jsonDecode(bodyJson) as Map<String, dynamic>);
      final row = await _loadFrozen();
      if (row != null) {
        _validateAck(row, ack);
        await _commitAck(row, ack, dek: dek, userId: userId);
      }
      return true;
    } on ApiError catch (e) {
      final row = await _loadFrozen();
      if (e.code == 'ITEM_CONFLICT' ||
          e.code == 'WATERMARK_CHANGED' ||
          e.code == 'EPOCH_CHANGED' ||
          e.code == 'INVALID_BATCH' ||
          e.code == 'INVALID_CIPHERTEXT') {
        if (row != null) await _thaw(row);
        debugPrint('[sync] 推送被拒 ${e.code}，冲突在下次 pull 后比对产出');
        // 冲突在下次 pull 后以内容比较产出。
        return false;
      }
      if (e.code == 'NETWORK' || e.isRetryable) {
        return false; // 提交结果未知：保留冻结请求，下次按 requestId 查询。
      }
      if (row != null) await _thaw(row);
      debugPrint('[sync] 推送永久失败: ${e.code}');
      rethrow;
    }
  }

  // ---------------------------------------------------- ack 校验与提交

  void _validateAck(SyncFrozenRow frozen, PushAck ack) {
    if (ack.requestId != frozen.requestId) {
      throw const SyncBlockedException('SYNC_PROTOCOL', 'ack requestId 不匹配');
    }
    final expectedSeq = frozen.expectedSeq;
    if (ack.seq != expectedSeq + 1) {
      throw const SyncBlockedException('SYNC_PROTOCOL', 'ack seq 算术校验失败');
    }
    final expectedEpoch = frozen.epoch + (frozen.replace ? 1 : 0);
    if (ack.epoch != expectedEpoch) {
      throw const SyncBlockedException('SYNC_PROTOCOL', 'ack epoch 算术校验失败');
    }
    // 冻结条目完整快照（payload/baseRevision 等逐字段比对）。
    final coveredRaw = jsonDecode(frozen.coveredJson) as List<dynamic>;
    if (ack.items.length != coveredRaw.length) {
      throw const SyncBlockedException('SYNC_PROTOCOL', 'ack 条目数不匹配');
    }
    final frozenByKey = <String, WireItem>{
      for (final raw in coveredRaw)
        (() {
          final wire = WireItem.fromJson(raw as Map<String, dynamic>);
          return '${wire.itemType.wire}:${wire.itemId}';
        })(): WireItem.fromJson(raw as Map<String, dynamic>),
    };
    for (final item in ack.items) {
      final key = '${item.itemType.wire}:${item.itemId}';
      final sent = frozenByKey[key];
      if (sent == null) {
        throw const SyncBlockedException('SYNC_PROTOCOL', 'ack 含未发送条目');
      }
      if (item.revision != sent.revision ||
          item.baseRevision != sent.baseRevision ||
          item.generation != sent.generation ||
          item.deleted != sent.deleted ||
          item.payload != sent.payload ||
          item.keyVersion != sent.keyVersion) {
        throw const SyncBlockedException('SYNC_PROTOCOL', 'ack 条目字段不匹配');
      }
    }
  }

  Future<void> _commitAck(
    SyncFrozenRow frozen,
    PushAck ack, {
    required List<int> dek,
    required int userId,
  }) async {
    await db.transaction(() async {
      for (final item in ack.items) {
        // shadow 更新（epoch 用 ack 值）。明文一并回写：墓碑即 'null'，
        // 保存条目解出本次提交的 portable JSON——否则 shadow 内容停在
        // 旧版本，同版本回声 pull 会在内容比对中被误判为协议阻塞。
        final String portableJson;
        if (item.deleted) {
          portableJson = 'null';
        } else {
          final plain = await ItemCipher.open(
            dek: dek,
            userId: userId,
            itemType: item.itemType,
            itemId: item.itemId,
            revision: item.revision,
            epoch: ack.epoch,
            deleted: false,
            payload: item.payload,
          );
          portableJson = utf8Text(plain);
        }
        await (db.update(db.syncShadowRows)
              ..where((t) => t.itemType.equals(item.itemType.wire) & t.itemId.equals(item.itemId)))
            .write(
          SyncShadowRowsCompanion(
            revision: Value(item.revision),
            epoch: Value(ack.epoch),
            deleted: Value(item.deleted),
            portableJson: Value(portableJson),
          ),
        );
        // 清 outbox：该身份 revision <= 提交值。
        await (db.delete(db.syncOutboxRows)..where((t) =>
                t.itemType.equals(item.itemType.wire) &
                t.itemId.equals(item.itemId) &
                t.revision.isSmallerOrEqualValue(item.revision)))
            .go();
      }
      await (db.delete(db.syncFrozenRows)..where((t) => t.id.equals(0))).go();
      await (db.update(db.syncMetaRows)..where((t) => t.id.equals(0))).write(
        SyncMetaRowsCompanion(cursor: Value(ack.seq), epoch: Value(ack.epoch)),
      );
    });
  }

  // ---------------------------------------------------- 本地编辑入队

  /// 本地编辑入队（UI 写路径唯一入口）。同一事务更新业务行与 outbox。
  Future<void> queueLocalEdit({
    required ItemType type,
    required String itemId,
    Object? entity, // null 表示删除（墓碑）
  }) async {
    if (localOnly) {
      if (entity == null) {
        await repo.removeEntity(type, itemId);
      } else {
        await repo.upsertEntity(type, entity);
      }
      return;
    }
    final deleted = entity == null;
    final portableJson = deleted ? 'null' : repo.encodePortable(type, entity);
    await db.transaction(() async {
      final meta = await db.ensureMeta();
      final generation = meta.generation + 1;
      // 本地修订：max(shadow.revision, 现有 outbox 最新 revision) + 1。
      final shadow = await (db.select(db.syncShadowRows)
            ..where((t) => t.itemType.equals(type.wire) & t.itemId.equals(itemId)))
          .getSingleOrNull();
      final queued = await (db.select(db.syncOutboxRows)
            ..where((t) => t.itemType.equals(type.wire) & t.itemId.equals(itemId)))
          .get();
      var maxQueued = 0;
      for (final q in queued) {
        if (q.revision > maxQueued) maxQueued = q.revision;
      }
      final baseRemote = shadow?.revision ?? 0;
      final base = baseRemote > maxQueued ? baseRemote : maxQueued;
      final revision = base + 1;

      if (deleted) {
        await repo.removeEntity(type, itemId);
      } else {
        await repo.upsertEntity(type, entity);
      }
      await db.into(db.syncOutboxRows).insert(SyncOutboxRowsCompanion.insert(
            itemType: type.wire,
            itemId: itemId,
            revision: revision,
            generation: generation,
            deleted: deleted,
            portableJson: portableJson,
            queuedAt: DateTime.now(),
          ));
      // 更新全局修订计数。
      await (db.update(db.syncMetaRows)..where((t) => t.id.equals(0))).write(
        SyncMetaRowsCompanion(generation: Value(generation)),
      );
    });
  }

  // ---------------------------------------------------- 冲突处理

  /// keep_local：以当前本地业务行为准生成新的 outbox 修订。
  Future<void> resolveKeepLocal(ItemType type, String itemId) async {
    final conflict = await (db.select(db.syncConflictRows)
          ..where((t) => t.itemType.equals(type.wire) & t.itemId.equals(itemId)))
        .getSingleOrNull();
    if (conflict == null) return;
    Object? entity;
    if (conflict.localPortableJson != null && conflict.localPortableJson != 'null') {
      entity = repo.decodePortable(type, itemId, conflict.localPortableJson!);
    }
    await (db.delete(db.syncConflictRows)
          ..where((t) => t.itemType.equals(type.wire) & t.itemId.equals(itemId)))
        .go();
    await queueLocalEdit(type: type, itemId: itemId, entity: entity);
  }

  /// use_cloud：应用冲突记录中的远端行。
  Future<void> resolveUseCloud(ItemType type, String itemId) async {
    final conflict = await (db.select(db.syncConflictRows)
          ..where((t) => t.itemType.equals(type.wire) & t.itemId.equals(itemId)))
        .getSingleOrNull();
    if (conflict == null) return;
    if (conflict.remotePortableJson == null) return;
    final wire = WireItem(
      itemType: type,
      itemId: itemId,
      revision: conflict.remoteRevision,
      deleted: conflict.remotePortableJson == 'null',
      payload: '',
    );
    final dek = await session.dek();
    if (dek == null) return;
    await db.transaction(() async {
      await _applyRowToBusiness(wire, conflict.remotePortableJson!, repo);
      await _upsertShadow(wire, conflict.remotePortableJson!, conflict.remoteEpoch, generation: 0);
      await (db.delete(db.syncConflictRows)
            ..where((t) => t.itemType.equals(type.wire) & t.itemId.equals(itemId)))
          .go();
      // 云端修订已高于本地排队：清空该身份排队。
      await (db.delete(db.syncOutboxRows)
            ..where((t) => t.itemType.equals(type.wire) & t.itemId.equals(itemId)))
          .go();
    });
  }

  // ---------------------------------------------------- 工具

  /// 将远端 portable 行应用到业务表（墓碑删除）。
  Future<void> _applyRowToBusiness(WireItem wire, String portableJson, ItemRepository repo) async {
    if (wire.deleted || portableJson == 'null') {
      await repo.removeEntity(wire.itemType, wire.itemId);
      return;
    }
    final entity = repo.decodePortable(wire.itemType, wire.itemId, portableJson);
    await repo.upsertEntity(wire.itemType, entity);
  }

  Future<String> _decryptWire(
    WireItem wire, {
    required List<int> dek,
    required int userId,
    required int defaultEpoch,
  }) async {
    final epoch = wire.epoch ?? defaultEpoch;
    if (wire.deleted) {
      final plain = await ItemCipher.open(
        dek: dek,
        userId: userId,
        itemType: wire.itemType,
        itemId: wire.itemId,
        revision: wire.revision,
        epoch: epoch,
        deleted: true,
        payload: wire.payload,
      );
      if (utf8.decode(plain) != 'null') {
        throw const SyncBlockedException('SYNC_CONTENT', '云端删除标记无效');
      }
      return 'null';
    }
    List<int> plain;
    try {
      plain = await ItemCipher.open(
        dek: dek,
        userId: userId,
        itemType: wire.itemType,
        itemId: wire.itemId,
        revision: wire.revision,
        epoch: epoch,
        deleted: false,
        payload: wire.payload,
      );
    } on AeadException {
      throw const SyncBlockedException('SYNC_CRYPTO', '条目解密失败');
    }
    final text = utf8Text(plain);
    if (text == 'null') {
      throw const SyncBlockedException('SYNC_CONTENT', '未删除条目的明文不能为 null');
    }
    // 校验 portable 结构可解码（不合法转冲突处理由上层兜底）。
    final raw = jsonDecode(text);
    if (raw is! Map<String, dynamic>) {
      throw const SyncBlockedException('SYNC_CONTENT', '云端条目格式无效');
    }
    PortableCodec.decodeRow(wire.itemType, wire.itemId, raw);
    return text;
  }

  Future<void> _upsertShadow(WireItem wire, String portableJson, int epoch, {required int generation}) async {
    await db.into(db.syncShadowRows).insertOnConflictUpdate(
          SyncShadowRowsCompanion.insert(
            itemType: wire.itemType.wire,
            itemId: wire.itemId,
            revision: wire.revision,
            generation: generation,
            deleted: wire.deleted,
            epoch: epoch,
            portableJson: portableJson,
          ),
        );
  }

  bool _dependsOnBlocked(ItemType type, Object? entity, Set<String> blocked) {
    if (entity == null) return false;
    final refs = <String>[];
    if (type == ItemType.group) {
      final parentId = (entity as GroupEntity).parentId;
      if (parentId != null && parentId.isNotEmpty) refs.add('group:$parentId');
    } else if (type == ItemType.profile) {
      final p = entity as ProfileEntity;
      if (p.groupId != null && p.groupId!.isNotEmpty) refs.add('group:${p.groupId}');
      if (p.vaultId != null && p.vaultId!.isNotEmpty) refs.add('vault:${p.vaultId}');
    }
    return refs.any(blocked.contains);
  }

  int _typeRank(ItemType t) => switch (t) {
        ItemType.group => 0,
        ItemType.vault => 1,
        ItemType.profile => 2,
        ItemType.snippet => 3,
      };

  /// 内容相等比较：忽略时间戳与 options.host_key_fingerprint，键序无关。
  bool _contentEquals(String a, String b) {
    if (a == b) return true;
    try {
      return jsonEncode(_canonical(jsonDecode(a))) == jsonEncode(_canonical(jsonDecode(b)));
    } on FormatException {
      return false;
    }
  }

  Object? _canonical(Object? value) {
    if (value is Map) {
      final keys = value.keys.cast<String>().toList()..sort();
      final out = <String, Object?>{};
      for (final k in keys) {
        if (k == 'created_at' || k == 'updated_at') continue;
        if (k == 'options' && value[k] is String) {
          try {
            final parsed = jsonDecode(value[k] as String);
            if (parsed is Map) {
              final copy = Map<String, Object?>.from(parsed);
              copy.remove('host_key_fingerprint');
              out[k] = copy;
              continue;
            }
          } on FormatException {
            // 保留原值。
          }
        }
        out[k] = _canonical(value[k]);
      }
      return out;
    }
    if (value is List) return value.map(_canonical).toList();
    return value;
  }
}

class _ShadowCandidate {
  final WireItem wire;
  final String portableJson;
  final int epoch;

  const _ShadowCandidate({required this.wire, required this.portableJson, required this.epoch});
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:eizhu_mobile/core/api/token_store.dart';
import 'package:eizhu_mobile/core/crypto/item_cipher.dart';
import 'package:eizhu_mobile/core/models/entities.dart';
import 'package:eizhu_mobile/core/portable/portable_codec.dart';
import 'package:eizhu_mobile/core/storage/database.dart';
import 'package:eizhu_mobile/core/storage/item_repository.dart';
import 'package:eizhu_mobile/core/storage/secure_store.dart';
import 'package:eizhu_mobile/core/sync/sync_api.dart';
import 'package:eizhu_mobile/core/sync/wire.dart';
import 'package:eizhu_mobile/core/sync/sync_engine.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/sync_fixture.dart';

/// 同步引擎验收：覆盖 API.md §10/§11 与桌面协议测试的关键场景。
void main() {
  late SyncFixture fixture;
  late AppDatabase db;
  late AppDatabase offlineDb;
  late ItemRepository repo;
  late ItemRepository offlineRepo;
  late SessionStore session;
  late SyncApi api;
  late SyncEngine engine;
  late Uint8List dek;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = SyncFixture();
    await fixture.start();
    fixture.envelope = {'version': 2}; // keysReady=true，允许 push。
    db = AppDatabase(NativeDatabase.memory());
    offlineDb = AppDatabase(NativeDatabase.memory());
    repo = ItemRepository(db);
    offlineRepo = ItemRepository(offlineDb);
    session = SessionStore(InMemorySecureStore());
    dek = utf8.encoder.convert('0123456789abcdef0123456789abcdef');
    await session.saveTokens(const TokenResponse(
      accessToken: 'at',
      refreshToken: 'rt',
      expiresIn: 900,
      user: SessionUser(
        id: 4242,
        email: 't@example.com',
        storageUsed: 0,
        storageQuota: 1,
        emailVerified: true,
        verificationRequired: false,
      ),
    ), receivedAtEpoch: 0);
    await session.saveDek(dek, '11111111-1111-4111-8111-111111111111');
    final dio = Dio(BaseOptions(
      baseUrl: fixture.baseUrl,
      validateStatus: (s) => s != null && s < 600,
      headers: {'Authorization': 'Bearer at'},
    ));
    api = SyncApi(dio);
    engine = SyncEngine(db: db, repo: repo, api: api, session: session);
  });

  tearDown(() async {
    await db.close();
    await offlineDb.close();
    await fixture.stop();
  });

  Future<void> initialize() async {
    await engine.confirmSetup(
      await engine.previewSetup(offline: offlineRepo),
      includeOffline: true,
    );
  }

  // 用 DEK 给 fixture 造一条远端加密条目（模拟其他设备写入）。
  Future<WireItem> encryptedWire(ItemType type, Object entity,
      {required int revision, required int baseRevision}) async {
    final itemId = switch (entity) {
      GroupEntity g => g.id,
      VaultEntity v => v.id,
      ProfileEntity p => p.id,
      SnippetEntity s => s.id,
      _ => throw ArgumentError(entity),
    };
    final portable = jsonEncode(PortableCodec.encodeRow(type, entity));
    final payload = await ItemCipher.seal(
      dek: dek,
      userId: 4242,
      itemType: type,
      itemId: itemId,
      revision: revision,
      epoch: fixture.epoch,
      deleted: false,
      plain: utf8.encode(portable),
    );
    return WireItem(
      itemType: type,
      itemId: itemId,
      revision: revision,
      baseRevision: baseRevision,
      generation: 1,
      deleted: false,
      payload: payload,
    );
  }

  test('首接预览不应用业务数据，确认后合并离线副本并记录云端冲突', () async {
    final phases = <SyncPhase>[];
    engine.progress.addListener(() => phases.add(engine.progress.value.phase));
    fixture.addRemoteChange(
      await encryptedWire(
        ItemType.group,
        const GroupEntity(
          id: 'g1',
          name: '生产组',
          icon: 'folder',
          sortOrder: 0,
          createdAt: '',
        ),
        revision: 1,
        baseRevision: 0,
      ),
    );
    const offlineGroup = GroupEntity(
      id: 'g-offline',
      name: '离线组',
      icon: '',
      sortOrder: 0,
      createdAt: '',
    );
    await offlineRepo.upsertEntity(ItemType.group, offlineGroup);
    await offlineRepo.upsertEntity(
      ItemType.group,
      const GroupEntity(
        id: 'g1',
        name: '离线版本',
        icon: '',
        sortOrder: 0,
        createdAt: '',
      ),
    );
    await engine.wake();
    expect(fixture.hitCount('snapshots'), 0);
    final preview = await engine.previewSetup(offline: offlineRepo);
    expect(preview.offlineCount, 2);
    expect(preview.accountCount, 0);
    expect(preview.cloudCount, 1);
    expect(fixture.hitCount('devices'), 1);
    expect(fixture.hitCount('push'), 0);
    expect(await repo.listGroups(), isEmpty);
    expect((await db.ensureMeta()).initialized, isFalse);
    await engine.confirmSetup(preview, includeOffline: true);
    await engine.wake();
    expect(phases, [
      SyncPhase.initial,
      SyncPhase.waiting,
      SyncPhase.syncing,
      SyncPhase.complete,
    ]);
    expect(engine.progress.value.lastSuccess, isNotNull);
    final meta = await db.ensureMeta();
    expect(meta.initialized, isTrue);
    expect(meta.cursor, fixture.seq);
    expect(meta.epoch, fixture.epoch);
    final groups = await repo.listGroups();
    expect(groups.map((g) => g.name), unorderedEquals(['生产组', '离线组']));
    expect(fixture.items, contains('group:g-offline'));
    final conflicts = await db.select(db.syncConflictRows).get();
    expect(conflicts.single.itemId, 'g1');
    expect(conflicts.single.localPortableJson, contains('离线版本'));
    expect(
      (await offlineRepo.listGroups()).map((group) => group.name),
      unorderedEquals(['离线组', '离线版本']),
    );
  });

  test('云端变动后重新预览，可只同步账号空间', () async {
    await offlineRepo.upsertEntity(
      ItemType.group,
      const GroupEntity(
        id: 'offline',
        name: '离线组',
        icon: '',
        sortOrder: 0,
        createdAt: '',
      ),
    );
    final stale = await engine.previewSetup(offline: offlineRepo);
    fixture.addRemoteChange(
      await encryptedWire(
        ItemType.group,
        const GroupEntity(
          id: 'cloud',
          name: '云端组',
          icon: '',
          sortOrder: 0,
          createdAt: '',
        ),
        revision: 1,
        baseRevision: 0,
      ),
    );
    await expectLater(
      engine.confirmSetup(stale, includeOffline: true),
      throwsA(
        isA<SyncBlockedException>().having(
          (e) => e.code,
          'code',
          'PREVIEW_CHANGED',
        ),
      ),
    );
    expect(await repo.listGroups(), isEmpty);
    final current = await engine.previewSetup(offline: offlineRepo);
    await engine.confirmSetup(current, includeOffline: false);
    await engine.wake();
    expect((await repo.listGroups()).single.id, 'cloud');
    expect((await offlineRepo.listGroups()).single.id, 'offline');
    expect(fixture.hitCount('push'), 0);
  });

  test('本地编辑→冻结→push→游标推进、outbox 清空', () async {
    await initialize();
    await engine.queueLocalEdit(
      type: ItemType.group,
      itemId: 'g-local',
      entity: const GroupEntity(id: 'g-local', name: '本地组', icon: '', sortOrder: 0, createdAt: ''),
    );
    await engine.wake();
    final meta = await db.ensureMeta();
    expect(meta.cursor, fixture.seq);
    expect(await db.select(db.syncOutboxRows).get(), isEmpty);
    expect(await db.select(db.syncFrozenRows).get(), isEmpty);
    expect(fixture.items.containsKey('group:g-local'), isTrue);
    final pushed = fixture.items['group:g-local']!;
    expect(pushed.revision, 1);
    expect(pushed.baseRevision, 0);
  });

  test('墓碑删除：deleted=true 且明文为 null', () async {
    await initialize();
    fixture.addRemoteChange(await encryptedWire(
      ItemType.snippet,
      const SnippetEntity(
          id: 's1', name: 'n', content: 'c', description: '', tags: [], isGlobal: false, createdAt: '', updatedAt: ''),
      revision: 1,
      baseRevision: 0,
    ));
    await engine.wake();
    await engine.queueLocalEdit(type: ItemType.snippet, itemId: 's1', entity: null);
    await engine.wake();
    final stored = fixture.items['snippet:s1']!;
    expect(stored.deleted, isTrue);
    expect(stored.revision, 2);
  });

  test('响应丢失：按 requestId 查询恢复，不重发正文', () async {
    await initialize();
    await engine.wake();
    final lastSuccess = engine.progress.value.lastSuccess;
    fixture.dropNextPush = true;
    await engine.queueLocalEdit(
      type: ItemType.group,
      itemId: 'g-lost',
      entity: const GroupEntity(id: 'g-lost', name: '丢失组', icon: '', sortOrder: 0, createdAt: ''),
    );
    await engine.wake();
    // 服务端已提交但客户端未确认：冻结请求保留。
    expect(engine.progress.value.phase, SyncPhase.failed);
    expect(engine.progress.value.lastSuccess, lastSuccess);
    final frozenBefore = await db.select(db.syncFrozenRows).get();
    expect(frozenBefore, isNotEmpty);
    final bodyBefore = frozenBefore.single.body;

    await engine.wake();
    expect(engine.progress.value.phase, SyncPhase.complete);
    // 恢复路径：GET requests/{id} 命中，不应出现第二次 push。
    final pushCount = fixture.requestBodies
        .where((b) => b.contains('g-lost'))
        .length;
    expect(pushCount, 1);
    expect(await db.select(db.syncFrozenRows).get(), isEmpty);
    final meta = await db.ensureMeta();
    expect(meta.cursor, fixture.seq);
    expect(bodyBefore, contains('g-lost'));
  });

  test('断连于服务端写库前：404 后逐字节重发', () async {
    await initialize();
    fixture.dropBeforePush = true;
    await engine.queueLocalEdit(
      type: ItemType.group,
      itemId: 'g-drop',
      entity: const GroupEntity(id: 'g-drop', name: '断连组', icon: '', sortOrder: 0, createdAt: ''),
    );
    await engine.wake();
    fixture.dropBeforePush = false;
    await engine.wake();
    // GET requests → 404 → 重发完全相同正文。
    final pushes = fixture.requestBodies.where((b) => b.contains('g-drop')).toList();
    expect(pushes.length, 2);
    expect(pushes[0], pushes[1], reason: '重发正文必须与冻结正文逐字节一致');
    final meta = await db.ensureMeta();
    expect(meta.cursor, fixture.seq);
  });

  test('ITEM_CONFLICT：远端先行修改，pull 后产生冲突记录', () async {
    await initialize();
    await engine.queueLocalEdit(
      type: ItemType.group,
      itemId: 'g-conf',
      entity: const GroupEntity(id: 'g-conf', name: '本地版本', icon: '', sortOrder: 0, createdAt: ''),
    );
    fixture.addRemoteChange(await encryptedWire(
      ItemType.group,
      const GroupEntity(id: 'g-conf', name: '远端版本', icon: '', sortOrder: 0, createdAt: ''),
      revision: 1,
      baseRevision: 0,
    ));
    await engine.wake();
    final conflicts = await db.select(db.syncConflictRows).get();
    expect(conflicts, isNotEmpty);
    expect(conflicts.single.itemId, 'g-conf');
    final group = (await repo.listGroups()).firstWhere((g) => g.id == 'g-conf');
    expect(group.name, '远端版本');
  });

  test('rebase：远端内容与本地排队一致 → 清 outbox 不冲突', () async {
    await initialize();
    const entity = GroupEntity(id: 'g-rebase', name: '同内容', icon: '', sortOrder: 5, createdAt: '');
    await engine.queueLocalEdit(type: ItemType.group, itemId: 'g-rebase', entity: entity);
    fixture.addRemoteChange(await encryptedWire(
      ItemType.group,
      entity,
      revision: 1,
      baseRevision: 0,
    ));
    await engine.wake();
    expect(await db.select(db.syncOutboxRows).get(), isEmpty, reason: '内容一致应自动 rebase');
    expect(await db.select(db.syncConflictRows).get(), isEmpty);
  });

  test('CURSOR_EXPIRED：转全量快照恢复', () async {
    await initialize();
    fixture.addRemoteChange(await encryptedWire(
      ItemType.vault,
      const VaultEntity(
          id: 'v-exp', name: '凭据', type: VaultType.password, username: 'u', remark: '',
          fingerprint: '', credential: Credential(password: 'p'), createdAt: '', updatedAt: ''),
      revision: 1,
      baseRevision: 0,
    ));
    fixture.expiredBefore = 1;
    await engine.wake();
    final meta = await db.ensureMeta();
    expect(meta.initialized, isTrue);
    expect(meta.cursor, fixture.seq);
    final vaults = await repo.listVaults();
    expect(vaults.any((v) => v.id == 'v-exp'), isTrue);
  });

  test('冲突处理：keep_local 以远端 revision 为基线重新提交', () async {
    await initialize();
    await engine.queueLocalEdit(
      type: ItemType.group,
      itemId: 'g-keep',
      entity: const GroupEntity(id: 'g-keep', name: '保留本地', icon: '', sortOrder: 0, createdAt: ''),
    );
    fixture.addRemoteChange(await encryptedWire(
      ItemType.group,
      const GroupEntity(id: 'g-keep', name: '云端版本', icon: '', sortOrder: 0, createdAt: ''),
      revision: 1,
      baseRevision: 0,
    ));
    await engine.wake();
    expect(await db.select(db.syncConflictRows).get(), isNotEmpty);
    await engine.resolveKeepLocal(ItemType.group, 'g-keep');
    await engine.wake();
    final pushed = fixture.items['group:g-keep']!;
    expect(pushed.revision, 2);
    expect(pushed.baseRevision, 1);
    expect(await db.select(db.syncConflictRows).get(), isEmpty);
  });

  test('依赖排除：被阻塞条目的引用者暂缓上传', () async {
    await initialize();
    await engine.queueLocalEdit(
      type: ItemType.group,
      itemId: 'g-block',
      entity: const GroupEntity(id: 'g-block', name: '冲突组', icon: '', sortOrder: 0, createdAt: ''),
    );
    await engine.queueLocalEdit(
      type: ItemType.profile,
      itemId: 'p-dep',
      entity: const ProfileEntity(
          id: 'p-dep', name: '依赖机', host: 'h', port: 22, username: 'u', authType: AuthType.none,
          groupId: 'g-block', tags: [], options: '', note: '', sortOrder: 0, createdAt: '', updatedAt: ''),
    );
    fixture.addRemoteChange(await encryptedWire(
      ItemType.group,
      const GroupEntity(id: 'g-block', name: '远端冲突组', icon: '', sortOrder: 0, createdAt: ''),
      revision: 1,
      baseRevision: 0,
    ));
    final seqBefore = fixture.seq;
    await engine.wake();
    expect(fixture.hitCount('push'), 0, reason: '冲突条目与其依赖都不应触发 push');
    expect(fixture.seq, seqBefore, reason: '水位不应被客户端推进');
  });
}

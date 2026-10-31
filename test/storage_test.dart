import 'package:eizhu_mobile/core/models/entities.dart';
import 'package:eizhu_mobile/core/portable/portable_codec.dart';
import 'package:eizhu_mobile/core/storage/database.dart';
import 'package:eizhu_mobile/core/storage/item_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ItemRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = ItemRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('deviceId 与同步元状态', () {
    test('首次生成并持久化，后续稳定', () async {
      final first = await db.ensureDeviceId();
      final second = await db.ensureDeviceId();
      expect(first, second);
      // UUID v4 格式。
      expect(
        RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')
            .hasMatch(first),
        isTrue,
        reason: 'deviceId 应为 UUID v4: $first',
      );
    });

    test('注销清空业务与同步数据但保留 deviceId', () async {
      final deviceId = await db.ensureDeviceId();
      await repo.upsertEntity(
        ItemType.group,
        const GroupEntity(id: 'g1', name: '分组', icon: '', sortOrder: 0, createdAt: ''),
      );
      final before = await db.wipeForLogout();
      expect(before, deviceId);
      expect(await repo.listGroups(), isEmpty);
    });
  });

  group('条目仓库往返', () {
    test('profile 明文凭据与字段往返', () async {
      const profile = ProfileEntity(
        id: 'p1',
        name: '生产机',
        host: '10.0.0.2',
        port: 2222,
        username: 'deploy',
        authType: AuthType.vault,
        icon: 'linux',
        vaultId: 'v1',
        groupId: 'g1',
        tags: ['prod', 'web'],
        options: '{"jump":{"type":"direct"}}',
        note: '备注',
        sortOrder: 3,
        createdAt: '2026-10-20T00:00:00Z',
        updatedAt: '2026-10-20T01:00:00Z',
      );
      await repo.upsertEntity(ItemType.profile, profile);
      final loaded = await repo.getProfile('p1');
      expect(loaded, isNotNull);
      expect(loaded!.name, '生产机');
      expect(loaded.port, 2222);
      expect(loaded.tags, ['prod', 'web']);
      expect(loaded.options, '{"jump":{"type":"direct"}}');
    });

    test('vault 凭据材料往返', () async {
      const vault = VaultEntity(
        id: 'v1',
        name: '密钥',
        type: VaultType.privateKey,
        username: '',
        remark: '',
        fingerprint: 'fp',
        credential: Credential(privateKey: 'KEYDATA', passphrase: 'pass'),
        createdAt: '',
        updatedAt: '',
      );
      await repo.upsertEntity(ItemType.vault, vault);
      final loaded = await repo.getVault('v1');
      expect(loaded!.credential?.privateKey, 'KEYDATA');
      expect(loaded.credential?.passphrase, 'pass');
      expect(loaded.createdAt, PortableCodec.zeroTime);
    });
  });
}

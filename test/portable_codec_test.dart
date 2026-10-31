import 'dart:convert';
import 'dart:io';

import 'package:eizhu_mobile/core/models/entities.dart';
import 'package:eizhu_mobile/core/portable/portable_codec.dart';
import 'package:flutter_test/flutter_test.dart';

/// 将 desktop-baseline 的 stored payload 行转为实体（测试辅助，等价于 workspace 导入）。
Object _storedToEntity(ItemType type, Map<String, dynamic> row) => switch (type) {
      ItemType.group => GroupEntity(
          id: row['id'],
          name: row['name'],
          parentId: row['parent_id'],
          icon: row['icon'] ?? '',
          sortOrder: row['sort_order'] ?? 0,
          createdAt: row['created_at'] ?? PortableCodec.zeroTime,
        ),
      ItemType.vault => VaultEntity(
          id: row['id'],
          name: row['name'],
          type: VaultTypeWire.fromWire(row['type']),
          username: row['username'] ?? '',
          remark: row['remark'] ?? '',
          fingerprint: row['fingerprint'] ?? '',
          credential: _storedCredential(row['credential']),
          createdAt: row['created_at'] ?? PortableCodec.zeroTime,
          updatedAt: row['updated_at'] ?? PortableCodec.zeroTime,
        ),
      ItemType.profile => ProfileEntity(
          id: row['id'],
          name: row['name'],
          host: row['host'],
          port: row['port'] ?? 22,
          username: row['username'] ?? '',
          authType: AuthTypeWire.fromWire(row['auth_type']),
          icon: row['icon'],
          vaultId: (row['vault_id'] == '' ? null : row['vault_id']),
          inlineCredential: _storedCredential(row['inline_credential']),
          proxyPassword: row['proxy_password'],
          groupId: (row['group_id'] == '' ? null : row['group_id']),
          tags: [...(row['tags'] as List? ?? [])],
          options: row['options'] ?? '',
          note: row['note'] ?? '',
          sortOrder: row['sort_order'] ?? 0,
          createdAt: row['created_at'] ?? PortableCodec.zeroTime,
          updatedAt: row['updated_at'] ?? PortableCodec.zeroTime,
        ),
      ItemType.snippet => SnippetEntity(
          id: row['id'],
          name: row['name'],
          content: row['content'],
          description: row['description'] ?? '',
          tags: [...(row['tags'] as List? ?? [])],
          isGlobal: row['is_global'] == true || row['is_global'] == 1,
          createdAt: row['created_at'] ?? PortableCodec.zeroTime,
          updatedAt: row['updated_at'] ?? PortableCodec.zeroTime,
        ),
    };

Credential? _storedCredential(Object? raw) {
  if (raw == null) return null;
  if (raw is! Map) return null;
  String? field(String key) {
    final v = raw[key];
    return v is String && v.isNotEmpty ? v : null;
  }

  return Credential(
    password: field('password'),
    privateKey: field('private_key'),
    publicKey: field('public_key'),
    passphrase: field('passphrase'),
  );
}

void main() {
  final fixtureFile = File('test/fixtures/payload-plain.json');
  final goldenFile = File('test/fixtures/portable-golden.json');

  group('portable 行与桌面端逐字节对拍', () {
    test('12 条 fixture 行的 portable JSON 与桌面 portable() 输出完全一致', () {
      final payload = jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>;
      final golden = jsonDecode(goldenFile.readAsStringSync()) as Map<String, dynamic>;
      final kinds = <ItemType, String>{
        ItemType.group: 'groups',
        ItemType.vault: 'vault',
        ItemType.profile: 'profiles',
        ItemType.snippet: 'snippets',
      };
      for (final entry in kinds.entries) {
        final rows = payload[entry.value]! as List<dynamic>;
        final goldens = golden[entry.key.name]! as List<dynamic>;
        expect(goldens.length, rows.length, reason: '${entry.key} 数量应一致');
        for (var i = 0; i < rows.length; i++) {
          final entity = _storedToEntity(entry.key, rows[i] as Map<String, dynamic>);
          final actual = jsonEncode(PortableCodec.encodeRow(entry.key, entity));
          expect(actual, goldens[i], reason: '${entry.key.name}[$i] 应与桌面输出逐字节一致');
        }
      }
    });
  });

  group('portable 往返（encode → decode → encode）', () {
    test('全部 fixture 行往返稳定', () {
      final payload = jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>;
      final kinds = <ItemType, String>{
        ItemType.group: 'groups',
        ItemType.vault: 'vault',
        ItemType.profile: 'profiles',
        ItemType.snippet: 'snippets',
      };
      for (final entry in kinds.entries) {
        final rows = payload[entry.value]! as List<dynamic>;
        for (var i = 0; i < rows.length; i++) {
          final row = rows[i] as Map<String, dynamic>;
          final entity = _storedToEntity(entry.key, row);
          final first = jsonEncode(PortableCodec.encodeRow(entry.key, entity));
          final decoded = PortableCodec.decodeRow(
            entry.key,
            row['id'] as String,
            jsonDecode(first) as Map<String, dynamic>,
          );
          final second = jsonEncode(PortableCodec.encodeRow(
            entry.key,
            decoded,
          ));
          expect(second, first, reason: '${entry.key.name}[$i] 往返应稳定');
        }
      }
    });
  });

  group('特殊格式', () {
    test('vault 旧格式 private_key\\0passphrase 解码', () {
      final entity = PortableCodec.decodeRow(ItemType.vault, 'v1', {
        'id': 'v1',
        'name': 'legacy',
        'type': 'private_key',
        'username': '',
        'remark': '',
        'fingerprint': '',
        'created_at': '',
        'updated_at': '',
        'data': 'PRIVATE\u0000secret',
      }) as VaultEntity;
      expect(entity.credential?.privateKey, 'PRIVATE');
      expect(entity.credential?.passphrase, 'secret');
    });

    test('vault 旧格式无口令', () {
      final entity = PortableCodec.decodeRow(ItemType.vault, 'v2', {
        'id': 'v2',
        'name': 'legacy2',
        'type': 'private_key',
        'username': '',
        'remark': '',
        'fingerprint': '',
        'created_at': '',
        'updated_at': '',
        'data': 'ONLYKEY',
      }) as VaultEntity;
      expect(entity.credential?.privateKey, 'ONLYKEY');
      expect(entity.credential?.passphrase, isNull);
    });

    test('profile options 剥离 host_key_fingerprint', () {
      final entity = PortableCodec.decodeRow(ItemType.profile, 'p1', {
        'id': 'p1',
        'name': 'n',
        'host': 'h',
        'port': 22,
        'username': 'u',
        'auth_type': 'password',
        'tags': '[]',
        'options': {'jump': {'type': 'direct'}, 'host_key_fingerprint': 'SHA256:xxx'},
        'sort_order': 0,
      }) as ProfileEntity;
      final decodedOptions = jsonDecode(entity.options) as Map<String, dynamic>;
      expect(decodedOptions.containsKey('host_key_fingerprint'), isFalse);
      expect(decodedOptions.containsKey('jump'), isTrue);
    });

    test('时间戳缺省补 zeroTime，空引用字段省略', () {
      final row = PortableCodec.encodeRow(
        ItemType.group,
        const GroupEntity(id: 'g', name: 'n', icon: '', sortOrder: 0, createdAt: ''),
      );
      expect(row['created_at'], PortableCodec.zeroTime);
      expect(row.containsKey('parent_id'), isFalse);
      final decoded = PortableCodec.decodeRow(
        ItemType.group,
        'g',
        Map<String, Object?>.of(row),
      ) as GroupEntity;
      expect(decoded.createdAt, PortableCodec.zeroTime);
      expect(decoded.parentId, isNull);
    });

    test('profile inline_credential/proxy_credential 位于键序末尾', () {
      final row = PortableCodec.encodeRow(
        ItemType.profile,
        ProfileEntity(
          id: 'p',
          name: 'n',
          host: 'h',
          port: 22,
          username: 'u',
          authType: AuthType.password,
          inlineCredential: const Credential(password: 'secret'),
          proxyPassword: 'proxy-pass',
          tags: const [],
          options: '',
          note: '',
          sortOrder: 0,
          createdAt: '',
          updatedAt: '',
        ),
      );
      final keys = row.keys.toList();
      expect(keys.last, 'proxy_credential');
      expect(keys[keys.length - 2], 'inline_credential');
      expect(row['inline_credential'], '{"password":"secret"}');
      expect(row['proxy_credential'], 'proxy-pass');
    });

    test('snippet is_global 输出整数', () {
      final row = PortableCodec.encodeRow(
        ItemType.snippet,
        const SnippetEntity(
          id: 's',
          name: 'n',
          content: 'c',
          description: '',
          tags: [],
          isGlobal: true,
          createdAt: '',
          updatedAt: '',
        ),
      );
      expect(row['is_global'], 1);
      expect(row['tags'], '[]');
    });

    test('id 不匹配拒绝解码', () {
      expect(
        () => PortableCodec.decodeRow(ItemType.group, 'expected', {
          'id': 'other',
          'name': 'n',
          'icon': '',
          'sort_order': 0,
          'created_at': '',
        }),
        throwsA(isA<PortableFormatException>()),
      );
    });
  });
}

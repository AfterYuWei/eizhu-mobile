import 'dart:convert';

import 'package:drift/drift.dart';

import '../models/entities.dart';
import '../portable/portable_codec.dart';
import 'database.dart';

typedef LocalItem = ({ItemType type, String id, Object entity});

/// 业务条目读写仓库：领域模型 ↔ drift 行，并生成 portable JSON。
///
/// 所有写操作只改本地视图并入 outbox（由 SyncEngine 负责上传），这里不做网络。
class ItemRepository {
  final AppDatabase db;

  ItemRepository(this.db);

  // ------------------------------------------------------------- groups

  Future<List<GroupEntity>> listGroups() async {
    final rows = await (db.select(db.groupRows)
          ..orderBy([(t) => OrderingTerm(expression: t.sortOrder)]))
        .get();
    return rows
        .map((r) => GroupEntity(
              id: r.id,
              name: r.name,
              parentId: r.parentId,
              icon: r.icon,
              sortOrder: r.sortOrder,
              createdAt: r.createdAt,
            ))
        .toList();
  }

  // -------------------------------------------------------------- vaults

  Future<List<VaultEntity>> listVaults() async {
    final rows = await (db.select(db.vaultRows)
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .get();
    return rows.map(_vaultFromRow).toList();
  }

  Future<VaultEntity?> getVault(String id) async {
    final row = await (db.select(db.vaultRows)..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _vaultFromRow(row);
  }

  // ------------------------------------------------------------ profiles

  Future<List<ProfileEntity>> listProfiles({String? groupId, String? search}) async {
    final query = db.select(db.profileRows);
    if (groupId != null) {
      query.where((t) => t.groupId.equals(groupId));
    }
    if (search != null && search.isNotEmpty) {
      final pattern = '%$search%';
      query.where((t) => t.name.like(pattern) | t.host.like(pattern) | t.username.like(pattern));
    }
    query.orderBy([(t) => OrderingTerm(expression: t.sortOrder)]);
    final rows = await query.get();
    return rows.map(_profileFromRow).toList();
  }

  Future<ProfileEntity?> getProfile(String id) async {
    final row = await (db.select(db.profileRows)..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _profileFromRow(row);
  }

  // ------------------------------------------------------------ snippets

  Future<List<SnippetEntity>> listSnippets() async {
    final rows = await (db.select(db.snippetRows)
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .get();
    return rows
        .map((r) => SnippetEntity(
              id: r.id,
              name: r.name,
              content: r.content,
              description: r.description,
              tags: _decodeTags(r.tagsJson),
              isGlobal: r.isGlobal,
              createdAt: r.createdAt,
              updatedAt: r.updatedAt,
            ))
        .toList();
  }

  // ------------------------------------------------- 同步引擎用的行转换

  Future<List<LocalItem>> listSyncItems() => db.transaction(
    () async => [
      for (final group in await listGroups())
        (type: ItemType.group, id: group.id, entity: group),
      for (final vault in await listVaults())
        (type: ItemType.vault, id: vault.id, entity: vault),
      for (final profile in await listProfiles())
        (type: ItemType.profile, id: profile.id, entity: profile),
      for (final snippet in await listSnippets())
        (type: ItemType.snippet, id: snippet.id, entity: snippet),
    ],
  );

  /// 从 portable JSON 解出实体（同步 apply 路径）。墓碑不适用（抛异常）。
  Object decodePortable(ItemType type, String itemId, String portableJson) {
    if (portableJson == 'null') throw const PortableFormatException('墓碑没有业务行');
    final raw = jsonDecode(portableJson);
    if (raw is! Map<String, dynamic>) throw const PortableFormatException('行不是 JSON 对象');
    return PortableCodec.decodeRow(type, itemId, raw);
  }

  /// 实体 → portable JSON 字符串（同步 draft/apply 路径）。
  String encodePortable(ItemType type, Object entity) =>
      jsonEncode(PortableCodec.encodeRow(type, entity));

  /// 实体 → 业务表行（同步 apply 或本地编辑路径，二者共用）。
  Future<void> upsertEntity(ItemType type, Object entity) {
    return switch (type) {
      ItemType.group => _upsertGroup(entity as GroupEntity),
      ItemType.vault => _upsertVault(entity as VaultEntity),
      ItemType.profile => _upsertProfile(entity as ProfileEntity),
      ItemType.snippet => _upsertSnippet(entity as SnippetEntity),
    };
  }

  Future<void> removeEntity(ItemType type, String itemId) => switch (type) {
        ItemType.group => (db.delete(db.groupRows)..where((t) => t.id.equals(itemId))).go(),
        ItemType.vault => (db.delete(db.vaultRows)..where((t) => t.id.equals(itemId))).go(),
        ItemType.profile => (db.delete(db.profileRows)..where((t) => t.id.equals(itemId))).go(),
        ItemType.snippet => (db.delete(db.snippetRows)..where((t) => t.id.equals(itemId))).go(),
      };

  // --------------------------------------------------------------- 内部

  Future<void> _upsertGroup(GroupEntity g) async {
    await db.into(db.groupRows).insertOnConflictUpdate(GroupRowsCompanion.insert(
          id: g.id,
          name: g.name,
          parentId: Value(g.parentId),
          icon: Value(g.icon),
          sortOrder: Value(g.sortOrder),
          createdAt: g.createdAt.isEmpty ? PortableCodec.zeroTime : g.createdAt,
        ));
  }

  Future<void> _upsertVault(VaultEntity v) async {
    await db.into(db.vaultRows).insertOnConflictUpdate(VaultRowsCompanion.insert(
          id: v.id,
          name: v.name,
          type: v.type.wire,
          username: Value(v.username),
          remark: Value(v.remark),
          fingerprint: Value(v.fingerprint),
          credentialJson: Value(jsonEncode(_credentialMap(v.credential))),
          createdAt: v.createdAt.isEmpty ? PortableCodec.zeroTime : v.createdAt,
          updatedAt: v.updatedAt.isEmpty ? PortableCodec.zeroTime : v.updatedAt,
        ));
  }

  Map<String, Object?> _credentialMap(Credential? c) => {
        if (c?.password != null) 'password': c!.password,
        if (c?.privateKey != null) 'private_key': c!.privateKey,
        if (c?.publicKey != null) 'public_key': c!.publicKey,
        if (c?.passphrase != null) 'passphrase': c!.passphrase,
      };

  Future<void> _upsertProfile(ProfileEntity p) async {
    await db.into(db.profileRows).insertOnConflictUpdate(ProfileRowsCompanion.insert(
          id: p.id,
          name: p.name,
          host: p.host,
          port: p.port,
          username: p.username,
          authType: p.authType.wire,
          icon: Value(p.icon),
          vaultId: Value(p.vaultId),
          inlineCredentialJson: Value(
              p.inlineCredential == null ? null : jsonEncode(_credentialMap(p.inlineCredential))),
          proxyPassword: Value(p.proxyPassword),
          groupId: Value(p.groupId),
          tagsJson: Value(jsonEncode(p.tags)),
          options: Value(p.options),
          note: Value(p.note),
          sortOrder: Value(p.sortOrder),
          createdAt: p.createdAt.isEmpty ? PortableCodec.zeroTime : p.createdAt,
          updatedAt: p.updatedAt.isEmpty ? PortableCodec.zeroTime : p.updatedAt,
        ));
  }

  Future<void> _upsertSnippet(SnippetEntity s) async {
    await db.into(db.snippetRows).insertOnConflictUpdate(SnippetRowsCompanion.insert(
          id: s.id,
          name: s.name,
          content: s.content,
          description: Value(s.description),
          tagsJson: Value(jsonEncode(s.tags)),
          isGlobal: Value(s.isGlobal),
          createdAt: s.createdAt.isEmpty ? PortableCodec.zeroTime : s.createdAt,
          updatedAt: s.updatedAt.isEmpty ? PortableCodec.zeroTime : s.updatedAt,
        ));
  }

  VaultEntity _vaultFromRow(VaultRow r) {
    Credential? credential;
    try {
      final map = jsonDecode(r.credentialJson);
      if (map is Map && map.isNotEmpty) {
        credential = Credential(
          password: _str(map['password']),
          privateKey: _str(map['private_key']),
          publicKey: _str(map['public_key']),
          passphrase: _str(map['passphrase']),
        );
      }
    } on FormatException {
      credential = null;
    }
    return VaultEntity(
      id: r.id,
      name: r.name,
      type: VaultTypeWire.fromWire(r.type),
      username: r.username,
      remark: r.remark,
      fingerprint: r.fingerprint,
      credential: credential,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );
  }

  ProfileEntity _profileFromRow(ProfileRow r) {
    Credential? inline;
    if (r.inlineCredentialJson != null && r.inlineCredentialJson!.isNotEmpty) {
      try {
        final map = jsonDecode(r.inlineCredentialJson!);
        if (map is Map && map.isNotEmpty) {
          inline = Credential(
            password: _str(map['password']),
            privateKey: _str(map['private_key']),
            publicKey: _str(map['public_key']),
            passphrase: _str(map['passphrase']),
          );
        }
      } on FormatException {
        inline = null;
      }
    }
    return ProfileEntity(
      id: r.id,
      name: r.name,
      host: r.host,
      port: r.port,
      username: r.username,
      authType: AuthTypeWire.fromWire(r.authType),
      icon: r.icon,
      vaultId: r.vaultId,
      inlineCredential: inline,
      proxyPassword: r.proxyPassword,
      groupId: r.groupId,
      tags: _decodeTags(r.tagsJson),
      options: r.options,
      note: r.note,
      sortOrder: r.sortOrder,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );
  }

  static String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

  static List<String> _decodeTags(String json) {
    try {
      final value = jsonDecode(json);
      if (value is List) return [for (final v in value) if (v is String) v];
    } on FormatException {
      // 忽略非法 tags。
    }
    return const [];
  }
}

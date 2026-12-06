import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/models/entities.dart';
import '../../core/storage/database.dart';

/// 分组流（按 sort_order）。
final StreamProvider<List<GroupEntity>> groupsProvider =
    StreamProvider<List<GroupEntity>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.groupRows)..orderBy([(t) => OrderingTerm(expression: t.sortOrder)]))
      .watch()
      .map((rows) => rows
          .map((r) => GroupEntity(
                id: r.id,
                name: r.name,
                parentId: r.parentId,
                icon: r.icon,
                sortOrder: r.sortOrder,
                createdAt: r.createdAt,
              ))
          .toList());
});

/// 服务器流。
final StreamProvider<List<ProfileEntity>> profilesProvider =
    StreamProvider<List<ProfileEntity>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.profileRows)
        ..orderBy([(t) => OrderingTerm(expression: t.sortOrder)]))
      .watch()
      .map((rows) => rows.map(_profileOf).toList());
});

/// 凭据流。
final StreamProvider<List<VaultEntity>> vaultsProvider =
    StreamProvider<List<VaultEntity>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.vaultRows)..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
      .watch()
      .map((rows) => rows.map(_vaultOf).toList());
});

/// 片段流。
final StreamProvider<List<SnippetEntity>> snippetsProvider =
    StreamProvider<List<SnippetEntity>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.snippetRows)..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
      .watch()
      .map((rows) => rows
          .map((r) => SnippetEntity(
                id: r.id,
                name: r.name,
                content: r.content,
                description: r.description,
                tags: _tagsOf(r.tagsJson),
                isGlobal: r.isGlobal,
                createdAt: r.createdAt,
                updatedAt: r.updatedAt,
              ))
          .toList());
});

/// 冲突数量。
final StreamProvider<int> conflictCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(databaseProvider);
  final countExp = db.syncConflictRows.itemId.count();
  return (db.selectOnly(db.syncConflictRows)..addColumns([countExp]))
      .watchSingleOrNull()
      .map((row) => row?.read(countExp) ?? 0);
});

/// 待上传数量（outbox）。
final StreamProvider<int> pendingCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(databaseProvider);
  final countExp = db.syncOutboxRows.sequence.count();
  return (db.selectOnly(db.syncOutboxRows)..addColumns([countExp]))
      .watchSingleOrNull()
      .map((row) => row?.read(countExp) ?? 0);
});

final syncInitializedProvider = StreamProvider<bool>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .select(db.syncMetaRows)
      .watchSingleOrNull()
      .map((row) => row?.initialized ?? false);
});

VaultEntity _vaultOf(VaultRow r) {
  Credential? credential;
  try {
    final map = _jsonObject(r.credentialJson);
    if (map != null) {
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

ProfileEntity _profileOf(ProfileRow r) {
  Credential? inline;
  if (r.inlineCredentialJson != null && r.inlineCredentialJson!.isNotEmpty) {
    try {
      final map = _jsonObject(r.inlineCredentialJson!);
      if (map != null) {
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
    tags: _tagsOf(r.tagsJson),
    options: r.options,
    note: r.note,
    sortOrder: r.sortOrder,
    createdAt: r.createdAt,
    updatedAt: r.updatedAt,
  );
}

Map<String, dynamic>? _jsonObject(String raw) {
  final value = jsonDecode(raw);
  return value is Map<String, dynamic> ? value : null;
}

List<String> _tagsOf(String json) {
  try {
    final value = jsonDecode(json);
    if (value is List) return [for (final v in value) if (v is String) v];
  } on FormatException {
    // 非法 tags 视为空。
  }
  return const [];
}

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

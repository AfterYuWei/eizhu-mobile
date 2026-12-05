import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/models/entities.dart';
import '../../core/sync/sync_engine.dart';

/// 本地保存成功后触发一次同步。同步失败（后端不可达/401 等）不回滚本地写入、
/// 也不抛给 UI——改动已在 outbox，等待周期轮询重试即可；否则后端故障会
/// 连坐保存操作（表现为保存转圈不结束）。
Future<void> _wakeQuietly(SyncEngine engine) async {
  try {
    await engine.wake();
  } catch (e) {
    debugPrint('[sync] wake failed（本地已保存，稍后重试同步）: $e');
  }
}

/// 条目写路径：UI → 引擎 outbox（本地行 + 队列），随后触发一次同步。
class ItemMutations {
  static const Uuid _uuid = Uuid();

  static String nowIso() => DateTime.now().toUtc().toIso8601String();

  /// 新建或更新分组。
  static Future<void> saveGroup(WidgetRef ref, GroupEntity existing, String name,
      {String? parentId, String icon = '', int sortOrder = 0}) async {
    final engine = ref.read(syncEngineProvider);
    final isNew = existing.id.isEmpty;
    final entity = GroupEntity(
      id: isNew ? _uuid.v4() : existing.id,
      name: name,
      parentId: parentId ?? existing.parentId,
      icon: existing.icon.isEmpty && isNew ? icon : existing.icon,
      sortOrder: isNew ? sortOrder : existing.sortOrder,
      createdAt: isNew ? nowIso() : existing.createdAt,
    );
    await engine.queueLocalEdit(type: ItemType.group, itemId: entity.id, entity: entity);
    await _wakeQuietly(engine);
  }

  static Future<void> deleteGroup(WidgetRef ref, GroupEntity group) async {
    final engine = ref.read(syncEngineProvider);
    await engine.queueLocalEdit(type: ItemType.group, itemId: group.id, entity: null);
    await _wakeQuietly(engine);
  }

  /// 新建或更新凭据。
  static Future<void> saveVault(
    WidgetRef ref,
    VaultEntity existing, {
    required String name,
    required VaultType type,
    required String username,
    required String remark,
    required Credential credential,
  }) async {
    final engine = ref.read(syncEngineProvider);
    final isNew = existing.id.isEmpty;
    final entity = VaultEntity(
      id: isNew ? _uuid.v4() : existing.id,
      name: name,
      type: type,
      username: username,
      remark: remark,
      fingerprint: existing.fingerprint,
      credential: credential,
      createdAt: isNew ? nowIso() : existing.createdAt,
      updatedAt: nowIso(),
    );
    await engine.queueLocalEdit(type: ItemType.vault, itemId: entity.id, entity: entity);
    await _wakeQuietly(engine);
  }

  static Future<void> deleteVault(WidgetRef ref, VaultEntity vault) async {
    final engine = ref.read(syncEngineProvider);
    await engine.queueLocalEdit(type: ItemType.vault, itemId: vault.id, entity: null);
    await _wakeQuietly(engine);
  }

  /// 新建或更新服务器。
  static Future<void> saveProfile(
    WidgetRef ref,
    ProfileEntity existing, {
    required String name,
    required String host,
    required int port,
    required String username,
    required AuthType authType,
    String? vaultId,
    Credential? inlineCredential,
    String? proxyPassword,
    String? groupId,
    String? icon,
    required List<String> tags,
    required String note,
    required String options,
  }) async {
    final engine = ref.read(syncEngineProvider);
    final isNew = existing.id.isEmpty;
    final entity = ProfileEntity(
      id: isNew ? _uuid.v4() : existing.id,
      name: name,
      host: host,
      port: port,
      username: username,
      authType: authType,
      vaultId: authType == AuthType.vault ? vaultId : null,
      inlineCredential: (authType == AuthType.password || authType == AuthType.key)
          ? ((inlineCredential?.isEmpty ?? true) ? null : inlineCredential)
          : null,
      proxyPassword: proxyPassword ?? existing.proxyPassword,
      groupId: groupId,
      // 未显式指定时保留既有图标（连接识别/同步来的），否则编辑即抹掉。
      icon: icon ?? existing.icon,
      tags: tags,
      options: options,
      note: note,
      sortOrder: existing.sortOrder,
      createdAt: isNew ? nowIso() : existing.createdAt,
      updatedAt: nowIso(),
    );
    await engine.queueLocalEdit(type: ItemType.profile, itemId: entity.id, entity: entity);
    await _wakeQuietly(engine);
  }

  /// 连接识别出的图标落库（仅自动管理键会走到这里，见调用方判断）。
  /// 同步失败不抛出——图标已入本地 outbox，等待周期重试。
  static Future<void> updateDetectedIcon(
    SyncEngine engine,
    ProfileEntity profile,
    String icon,
  ) async {
    final entity = ProfileEntity(
      id: profile.id,
      name: profile.name,
      host: profile.host,
      port: profile.port,
      username: profile.username,
      authType: profile.authType,
      icon: icon,
      vaultId: profile.vaultId,
      inlineCredential: profile.inlineCredential,
      proxyPassword: profile.proxyPassword,
      groupId: profile.groupId,
      tags: profile.tags,
      options: profile.options,
      note: profile.note,
      sortOrder: profile.sortOrder,
      createdAt: profile.createdAt,
      updatedAt: nowIso(),
    );
    await engine.queueLocalEdit(type: ItemType.profile, itemId: entity.id, entity: entity);
    await _wakeQuietly(engine);
  }

  static Future<void> deleteProfile(WidgetRef ref, ProfileEntity profile) async {
    final engine = ref.read(syncEngineProvider);
    await engine.queueLocalEdit(type: ItemType.profile, itemId: profile.id, entity: null);
    await _wakeQuietly(engine);
  }

  /// 新建或更新片段。
  static Future<void> saveSnippet(
    WidgetRef ref,
    SnippetEntity existing, {
    required String name,
    required String content,
    required String description,
    required List<String> tags,
    required bool isGlobal,
  }) async {
    final engine = ref.read(syncEngineProvider);
    final isNew = existing.id.isEmpty;
    final entity = SnippetEntity(
      id: isNew ? _uuid.v4() : existing.id,
      name: name,
      content: content,
      description: description,
      tags: tags,
      isGlobal: isGlobal,
      createdAt: isNew ? nowIso() : existing.createdAt,
      updatedAt: nowIso(),
    );
    await engine.queueLocalEdit(type: ItemType.snippet, itemId: entity.id, entity: entity);
    await _wakeQuietly(engine);
  }

  static Future<void> deleteSnippet(WidgetRef ref, SnippetEntity snippet) async {
    final engine = ref.read(syncEngineProvider);
    await engine.queueLocalEdit(type: ItemType.snippet, itemId: snippet.id, entity: null);
    await _wakeQuietly(engine);
  }
}

/// 空实体模板（新建时使用）。
const emptyGroup = GroupEntity(id: '', name: '', icon: '', sortOrder: 0, createdAt: '');
const emptyVault = VaultEntity(
    id: '', name: '', type: VaultType.password, username: '', remark: '', fingerprint: '', createdAt: '', updatedAt: '');
final emptyProfile = ProfileEntity(
    id: '',
    name: '',
    host: '',
    port: 22,
    username: 'root',
    authType: AuthType.password,
    tags: const [],
    options: '',
    note: '',
    sortOrder: 0,
    createdAt: '',
    updatedAt: '');
const emptySnippet = SnippetEntity(
    id: '', name: '', content: '', description: '', tags: [], isGlobal: false, createdAt: '', updatedAt: '');

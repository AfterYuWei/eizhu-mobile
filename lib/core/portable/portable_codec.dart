import 'dart:convert';

import '../models/entities.dart';

/// portable row 编解码（API.md §7.2，权威实现在桌面 `sync/model.ts` + `local/model.ts`）。
///
/// 规则要点：
/// - optional 空字段省略，不输出 null/''；
/// - profile 的 `tags`/`options` 双重 JSON 字符串；`inline_credential`/`proxy_credential`
///   在输出对象**末尾**（与 TS 展开顺序一致）；
/// - vault `data`：password → 明文串；private_key → `\u0001` + credential JSON；
///   旧格式兼容 `private_key\0passphrase`；
/// - snippet `is_global` 是整数 0/1，`tags` 是 JSON 字符串；
/// - 时间戳缺省 `0001-01-01T00:00:00Z`。
class PortableCodec {
  static const String zeroTime = '0001-01-01T00:00:00Z';

  // ---------------------------------------------------------------- encode

  static Map<String, Object?> encodeRow(ItemType type, Object entity) => switch (type) {
        ItemType.group => _portableGroup(entity as GroupEntity),
        ItemType.vault => _portableVault(entity as VaultEntity),
        ItemType.profile => _portableProfile(entity as ProfileEntity),
        ItemType.snippet => _portableSnippet(entity as SnippetEntity),
      };

  static String encodeJson(ItemType type, Object entity) =>
      jsonEncode(encodeRow(type, entity));

  static Map<String, Object?> _portableGroup(GroupEntity g) => {
        'id': g.id,
        'name': g.name,
        if (g.parentId != null && g.parentId!.isNotEmpty) 'parent_id': g.parentId,
        'icon': g.icon,
        'sort_order': g.sortOrder,
        'created_at': g.createdAt.isEmpty ? zeroTime : g.createdAt,
      };

  static Map<String, Object?> _portableVault(VaultEntity v) {
    // 与 TS 一致：data 键位于对象末尾（credential 移除后追加）。
    final data = switch (v.type) {
      VaultType.password => v.credential?.password ?? '',
      VaultType.privateKey => '\u0001${jsonEncode(_orderedCredential(v.credential))}',
    };
    return {
      'id': v.id,
      'name': v.name,
      'type': v.type.wire,
      'username': v.username,
      'remark': v.remark,
      'fingerprint': v.fingerprint,
      'created_at': v.createdAt.isEmpty ? zeroTime : v.createdAt,
      'updated_at': v.updatedAt.isEmpty ? zeroTime : v.updatedAt,
      'data': data,
    };
  }

  static Map<String, Object?> _portableProfile(ProfileEntity p) {
    final row = <String, Object?>{
      'id': p.id,
      'name': p.name,
      'host': p.host,
      'port': p.port,
      'username': p.username,
      'auth_type': p.authType.wire,
      if (p.icon != null && p.icon!.isNotEmpty) 'icon': p.icon,
      if (p.vaultId != null && p.vaultId!.isNotEmpty) 'vault_id': p.vaultId,
      if (p.groupId != null && p.groupId!.isNotEmpty) 'group_id': p.groupId,
      'tags': jsonEncode(p.tags),
      if (p.options.isNotEmpty) 'options': _portableOptions(p.options),
      if (p.note.isNotEmpty) 'note': p.note,
      'sort_order': p.sortOrder,
      'created_at': p.createdAt.isEmpty ? zeroTime : p.createdAt,
      'updated_at': p.updatedAt.isEmpty ? zeroTime : p.updatedAt,
      // 与 TS 展开顺序一致：这两个键总是输出且位于末尾。
      'inline_credential':
          (p.inlineCredential != null && !p.inlineCredential!.isEmpty)
              ? jsonEncode(_orderedCredential(p.inlineCredential))
              : '',
      'proxy_credential': p.proxyPassword ?? '',
    };
    return row;
  }

  static Map<String, Object?> _portableSnippet(SnippetEntity s) => {
        'id': s.id,
        'name': s.name,
        'content': s.content,
        if (s.description.isNotEmpty) 'description': s.description,
        'tags': jsonEncode(s.tags),
        'is_global': s.isGlobal ? 1 : 0,
        'created_at': s.createdAt.isEmpty ? zeroTime : s.createdAt,
        'updated_at': s.updatedAt.isEmpty ? zeroTime : s.updatedAt,
      };

  /// credential 的规范键序：password, private_key, public_key, passphrase（空值省略）。
  static Map<String, Object?> _orderedCredential(Credential? c) {
    if (c == null) return {};
    return {
      if (c.password != null && c.password!.isNotEmpty) 'password': c.password,
      if (c.privateKey != null && c.privateKey!.isNotEmpty) 'private_key': c.privateKey,
      if (c.publicKey != null && c.publicKey!.isNotEmpty) 'public_key': c.publicKey,
      if (c.passphrase != null && c.passphrase!.isNotEmpty) 'passphrase': c.passphrase,
    };
  }

  /// 解析 options 字符串、移除 host_key_fingerprint 后再序列化。
  static String _portableOptions(String options) {
    final value = jsonDecode(options);
    if (value is Map<String, dynamic>) {
      final copy = Map<String, Object?>.of(value);
      copy.remove('host_key_fingerprint');
      return jsonEncode(copy);
    }
    return jsonEncode(value);
  }

  // ---------------------------------------------------------------- decode

  /// 解密后的 portable JSON（[raw]）转实体。格式非法抛 [PortableFormatException]。
  static Object decodeRow(ItemType type, String itemId, Map<String, Object?> raw) {
    if (raw['id'] != itemId) {
      throw PortableFormatException('条目 id 与身份不一致');
    }
    final v = Map<String, Object?>.of(raw);
    for (final k in ['parent_id', 'group_id', 'vault_id']) {
      final value = v[k];
      if (value == null || value == '') v.remove(k);
    }
    final tags = v['tags'];
    if (tags is String) {
      try {
        v['tags'] = jsonDecode(tags);
      } on FormatException {
        throw PortableFormatException('tags 不是有效 JSON');
      }
    }
    return switch (type) {
      ItemType.group => _groupFrom(v),
      ItemType.vault => _vaultFrom(v),
      ItemType.profile => _profileFrom(v),
      ItemType.snippet => _snippetFrom(v),
    };
  }

  static GroupEntity _groupFrom(Map<String, Object?> v) {
    return GroupEntity(
      id: _requireId(v),
      name: _requireString(v, 'name', maxLength: 512),
      parentId: _optionalString(v, 'parent_id'),
      icon: _stringOr(v, 'icon', ''),
      sortOrder: _intOr(v, 'sort_order', 0),
      createdAt: _timeOr(v, 'created_at'),
    );
  }

  static VaultEntity _vaultFrom(Map<String, Object?> v) {
    final data = v['data'];
    if (data is! String) throw const PortableFormatException('vault 缺少 data 字段');
    final type = VaultTypeWire.fromWire(_requireString(v, 'type'));
    Credential credential;
    if (type == VaultType.password) {
      credential = Credential(password: data);
    } else if (data.startsWith('\u0001')) {
      try {
        final parsed = jsonDecode(data.substring(1));
        credential = _credentialFrom(parsed);
      } on FormatException {
        throw const PortableFormatException('私钥凭据 JSON 无效');
      }
    } else {
      // 旧格式：private_key\0passphrase。
      final idx = data.indexOf('\u0000');
      final privateKey = idx >= 0 ? data.substring(0, idx) : data;
      final passphrase = idx >= 0 ? data.substring(idx + 1) : null;
      credential = Credential(
        privateKey: privateKey,
        passphrase: (passphrase != null && passphrase.isNotEmpty) ? passphrase : null,
      );
    }
    return VaultEntity(
      id: _requireId(v),
      name: _requireString(v, 'name', maxLength: 512),
      type: type,
      username: _stringOr(v, 'username', ''),
      remark: _stringOr(v, 'remark', ''),
      fingerprint: _stringOr(v, 'fingerprint', ''),
      credential: credential,
      createdAt: _timeOr(v, 'created_at'),
      updatedAt: _timeOr(v, 'updated_at'),
    );
  }

  static ProfileEntity _profileFrom(Map<String, Object?> v) {
    // inline_credential: JSON 字符串；空字符串视为无。
    Credential? inline;
    final inlineRaw = v['inline_credential'];
    if (inlineRaw is String && inlineRaw.isNotEmpty) {
      try {
        inline = _credentialFrom(jsonDecode(inlineRaw));
      } on FormatException {
        throw const PortableFormatException('inline_credential JSON 无效');
      }
    }
    // proxy_credential → proxy_password（非空才设置）。
    String? proxyPassword;
    final proxyRaw = v['proxy_credential'];
    if (proxyRaw is String && proxyRaw.isNotEmpty) proxyPassword = proxyRaw;

    // options：对象先转字符串，再走 portableOptions（删 host_key_fingerprint）。
    var options = '';
    final optionsRaw = v['options'];
    if (optionsRaw is Map) {
      final copy = Map<String, Object?>.from(optionsRaw);
      copy.remove('host_key_fingerprint');
      options = jsonEncode(copy);
    } else if (optionsRaw is String && optionsRaw.isNotEmpty) {
      try {
        options = _portableOptions(optionsRaw);
      } on FormatException {
        // 非法 options 保留原样，交由依赖校验/冲突处理（与 TS 一致）。
        options = optionsRaw;
      }
    }

    final tagsRaw = v['tags'];
    final tags = <String>[];
    if (tagsRaw is List) {
      for (final t in tagsRaw) {
        if (t is String) tags.add(t);
      }
    }

    final authTypeRaw = _requireString(v, 'auth_type');
    return ProfileEntity(
      id: _requireId(v),
      name: _stringOr(v, 'name', ''),
      host: _requireString(v, 'host', maxLength: 512),
      port: _intOr(v, 'port', 22),
      username: _stringOr(v, 'username', ''),
      authType: AuthTypeWire.fromWire(authTypeRaw),
      icon: _optionalString(v, 'icon'),
      vaultId: _optionalString(v, 'vault_id'),
      inlineCredential: inline,
      proxyPassword: proxyPassword,
      groupId: _optionalString(v, 'group_id'),
      tags: tags,
      options: options,
      note: _stringOr(v, 'note', ''),
      sortOrder: _intOr(v, 'sort_order', 0),
      createdAt: _timeOr(v, 'created_at'),
      updatedAt: _timeOr(v, 'updated_at'),
    );
  }

  static SnippetEntity _snippetFrom(Map<String, Object?> v) {
    final isGlobalRaw = v['is_global'];
    final isGlobal = isGlobalRaw == true || isGlobalRaw == 1;
    final tagsRaw = v['tags'];
    final tags = <String>[];
    if (tagsRaw is List) {
      for (final t in tagsRaw) {
        if (t is String) tags.add(t);
      }
    }
    return SnippetEntity(
      id: _requireId(v),
      name: _requireString(v, 'name', maxLength: 512),
      content: _requireString(v, 'content', maxLength: 1024 * 1024),
      description: _stringOr(v, 'description', ''),
      tags: tags,
      isGlobal: isGlobal,
      createdAt: _timeOr(v, 'created_at'),
      updatedAt: _timeOr(v, 'updated_at'),
    );
  }

  static Credential _credentialFrom(Object? parsed) {
    if (parsed == null) return const Credential();
    if (parsed is! Map) return const Credential();
    String? field(String key) {
      final value = parsed[key];
      return value is String && value.isNotEmpty ? value : null;
    }

    return Credential(
      password: field('password'),
      privateKey: field('private_key'),
      publicKey: field('public_key'),
      passphrase: field('passphrase'),
    );
  }

  static String _requireId(Map<String, Object?> v) {
    final id = v['id'];
    if (id is! String || id.isEmpty || id.length > 160) {
      throw const PortableFormatException('条目 id 无效');
    }
    return id;
  }

  static String _requireString(Map<String, Object?> v, String key, {int? maxLength}) {
    final value = v[key];
    if (value is! String) throw PortableFormatException('缺少字段 $key');
    if (maxLength != null && value.length > maxLength) {
      throw PortableFormatException('字段 $key 超长');
    }
    return value;
  }

  static String _stringOr(Map<String, Object?> v, String key, String fallback) {
    final value = v[key];
    return value is String ? value : fallback;
  }

  static String? _optionalString(Map<String, Object?> v, String key) {
    final value = v[key];
    if (value is! String || value.isEmpty) return null;
    if (value.length > 160) throw PortableFormatException('字段 $key 超长');
    return value;
  }

  static int _intOr(Map<String, Object?> v, String key, int fallback) {
    final value = v[key];
    return value is int ? value : fallback;
  }

  static String _timeOr(Map<String, Object?> v, String key) {
    final value = v[key];
    if (value is! String || value.isEmpty) return zeroTime;
    return value;
  }
}

class PortableFormatException implements Exception {
  final String message;

  const PortableFormatException(this.message);

  @override
  String toString() => 'PortableFormatException: $message';
}

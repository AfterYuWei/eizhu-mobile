/// 条目类型（API.md §6.5：仅限这四类）。
enum ItemType {
  group('group'),
  vault('vault'),
  profile('profile'),
  snippet('snippet');

  final String wire;

  const ItemType(this.wire);

  static ItemType fromWire(String value) => ItemType.values.firstWhere(
        (t) => t.wire == value,
        orElse: () => throw ArgumentError('未知条目类型: $value'),
      );
}

/// 凭据材料（对应 contracts `credentialSchema`，字段均可选、字符串 ≤1MiB）。
class Credential {
  final String? password;
  final String? privateKey;
  final String? publicKey;
  final String? passphrase;

  const Credential({this.password, this.privateKey, this.publicKey, this.passphrase});

  bool get isEmpty =>
      (password == null || password!.isEmpty) &&
      (privateKey == null || privateKey!.isEmpty) &&
      (publicKey == null || publicKey!.isEmpty) &&
      (passphrase == null || passphrase!.isEmpty);

  Credential copyWith({
    String? password,
    String? privateKey,
    String? publicKey,
    String? passphrase,
  }) =>
      Credential(
        password: password ?? this.password,
        privateKey: privateKey ?? this.privateKey,
        publicKey: publicKey ?? this.publicKey,
        passphrase: passphrase ?? this.passphrase,
      );

  @override
  bool operator ==(Object other) =>
      other is Credential &&
      other.password == password &&
      other.privateKey == privateKey &&
      other.publicKey == publicKey &&
      other.passphrase == passphrase;

  @override
  int get hashCode => Object.hash(password, privateKey, publicKey, passphrase);
}

enum VaultType { password, privateKey }

extension VaultTypeWire on VaultType {
  String get wire => this == VaultType.password ? 'password' : 'private_key';

  static VaultType fromWire(String value) => value == 'private_key' ? VaultType.privateKey : VaultType.password;
}

enum AuthType { none, password, key, agent, vault }

extension AuthTypeWire on AuthType {
  String get wire => switch (this) {
        AuthType.none => 'none',
        AuthType.password => 'password',
        AuthType.key => 'key',
        AuthType.agent => 'agent',
        AuthType.vault => 'vault',
      };

  static AuthType fromWire(String value) => AuthType.values.firstWhere(
        (t) => t.wire == value,
        orElse: () => throw ArgumentError('未知认证方式: $value'),
      );
}

/// 分组。
class GroupEntity {
  final String id;
  final String name;
  final String? parentId;
  final String icon;
  final int sortOrder;
  final String createdAt;

  const GroupEntity({
    required this.id,
    required this.name,
    this.parentId,
    required this.icon,
    required this.sortOrder,
    required this.createdAt,
  });

  GroupEntity copyWith({
    String? name,
    String? parentId,
    bool clearParentId = false,
    String? icon,
    int? sortOrder,
  }) =>
      GroupEntity(
        id: id,
        name: name ?? this.name,
        parentId: clearParentId ? null : (parentId ?? this.parentId),
        icon: icon ?? this.icon,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt,
      );
}

/// 凭据条目（vault）。credential 明文只在 DEK 解密后的内存中出现。
class VaultEntity {
  final String id;
  final String name;
  final VaultType type;
  final String username;
  final String remark;
  final String fingerprint;
  final Credential? credential;
  final String createdAt;
  final String updatedAt;

  const VaultEntity({
    required this.id,
    required this.name,
    required this.type,
    required this.username,
    required this.remark,
    required this.fingerprint,
    this.credential,
    required this.createdAt,
    required this.updatedAt,
  });

  VaultEntity copyWith({
    String? name,
    VaultType? type,
    String? username,
    String? remark,
    String? fingerprint,
    Credential? credential,
  }) =>
      VaultEntity(
        id: id,
        name: name ?? this.name,
        type: type ?? this.type,
        username: username ?? this.username,
        remark: remark ?? this.remark,
        fingerprint: fingerprint ?? this.fingerprint,
        credential: credential ?? this.credential,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}

/// 服务器连接条目（profile）。
class ProfileEntity {
  final String id;
  final String name;
  final String host;
  final int port;
  final String username;
  final AuthType authType;
  final String? icon;
  final String? vaultId;
  final Credential? inlineCredential;
  final String? proxyPassword;
  final String? groupId;
  final List<String> tags;
  final String options;
  final String note;
  final int sortOrder;
  final String createdAt;
  final String updatedAt;

  const ProfileEntity({
    required this.id,
    required this.name,
    required this.host,
    required this.port,
    required this.username,
    required this.authType,
    this.icon,
    this.vaultId,
    this.inlineCredential,
    this.proxyPassword,
    this.groupId,
    required this.tags,
    required this.options,
    required this.note,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
  });

  ProfileEntity copyWith({
    String? name,
    String? host,
    int? port,
    String? username,
    AuthType? authType,
    String? icon,
    bool clearIcon = false,
    String? vaultId,
    bool clearVaultId = false,
    Credential? inlineCredential,
    String? proxyPassword,
    String? groupId,
    bool clearGroupId = false,
    List<String>? tags,
    String? options,
    String? note,
    int? sortOrder,
  }) =>
      ProfileEntity(
        id: id,
        name: name ?? this.name,
        host: host ?? this.host,
        port: port ?? this.port,
        username: username ?? this.username,
        authType: authType ?? this.authType,
        icon: clearIcon ? null : (icon ?? this.icon),
        vaultId: clearVaultId ? null : (vaultId ?? this.vaultId),
        inlineCredential: inlineCredential ?? this.inlineCredential,
        proxyPassword: proxyPassword ?? this.proxyPassword,
        groupId: clearGroupId ? null : (groupId ?? this.groupId),
        tags: tags ?? this.tags,
        options: options ?? this.options,
        note: note ?? this.note,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}

/// 命令片段条目（snippet）。
class SnippetEntity {
  final String id;
  final String name;
  final String content;
  final String description;
  final List<String> tags;
  final bool isGlobal;
  final String createdAt;
  final String updatedAt;

  const SnippetEntity({
    required this.id,
    required this.name,
    required this.content,
    required this.description,
    required this.tags,
    required this.isGlobal,
    required this.createdAt,
    required this.updatedAt,
  });

  SnippetEntity copyWith({
    String? name,
    String? content,
    String? description,
    List<String>? tags,
    bool? isGlobal,
  }) =>
      SnippetEntity(
        id: id,
        name: name ?? this.name,
        content: content ?? this.content,
        description: description ?? this.description,
        tags: tags ?? this.tags,
        isGlobal: isGlobal ?? this.isGlobal,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $GroupRowsTable extends GroupRows
    with TableInfo<$GroupRowsTable, GroupRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroupRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    parentId,
    icon,
    sortOrder,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'group_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<GroupRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GroupRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroupRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $GroupRowsTable createAlias(String alias) {
    return $GroupRowsTable(attachedDatabase, alias);
  }
}

class GroupRow extends DataClass implements Insertable<GroupRow> {
  final String id;
  final String name;
  final String? parentId;
  final String icon;
  final int sortOrder;
  final String createdAt;
  const GroupRow({
    required this.id,
    required this.name,
    this.parentId,
    required this.icon,
    required this.sortOrder,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['icon'] = Variable<String>(icon);
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  GroupRowsCompanion toCompanion(bool nullToAbsent) {
    return GroupRowsCompanion(
      id: Value(id),
      name: Value(name),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      icon: Value(icon),
      sortOrder: Value(sortOrder),
      createdAt: Value(createdAt),
    );
  }

  factory GroupRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroupRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      icon: serializer.fromJson<String>(json['icon']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'parentId': serializer.toJson<String?>(parentId),
      'icon': serializer.toJson<String>(icon),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<String>(createdAt),
    };
  }

  GroupRow copyWith({
    String? id,
    String? name,
    Value<String?> parentId = const Value.absent(),
    String? icon,
    int? sortOrder,
    String? createdAt,
  }) => GroupRow(
    id: id ?? this.id,
    name: name ?? this.name,
    parentId: parentId.present ? parentId.value : this.parentId,
    icon: icon ?? this.icon,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt ?? this.createdAt,
  );
  GroupRow copyWithCompanion(GroupRowsCompanion data) {
    return GroupRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      icon: data.icon.present ? data.icon.value : this.icon,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroupRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId, ')
          ..write('icon: $icon, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, parentId, icon, sortOrder, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GroupRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.parentId == this.parentId &&
          other.icon == this.icon &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt);
}

class GroupRowsCompanion extends UpdateCompanion<GroupRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> parentId;
  final Value<String> icon;
  final Value<int> sortOrder;
  final Value<String> createdAt;
  final Value<int> rowid;
  const GroupRowsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.parentId = const Value.absent(),
    this.icon = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GroupRowsCompanion.insert({
    required String id,
    required String name,
    this.parentId = const Value.absent(),
    this.icon = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required String createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<GroupRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? parentId,
    Expression<String>? icon,
    Expression<int>? sortOrder,
    Expression<String>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (parentId != null) 'parent_id': parentId,
      if (icon != null) 'icon': icon,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GroupRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? parentId,
    Value<String>? icon,
    Value<int>? sortOrder,
    Value<String>? createdAt,
    Value<int>? rowid,
  }) {
    return GroupRowsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      parentId: parentId ?? this.parentId,
      icon: icon ?? this.icon,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GroupRowsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId, ')
          ..write('icon: $icon, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VaultRowsTable extends VaultRows
    with TableInfo<$VaultRowsTable, VaultRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VaultRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _remarkMeta = const VerificationMeta('remark');
  @override
  late final GeneratedColumn<String> remark = GeneratedColumn<String>(
    'remark',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _fingerprintMeta = const VerificationMeta(
    'fingerprint',
  );
  @override
  late final GeneratedColumn<String> fingerprint = GeneratedColumn<String>(
    'fingerprint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _credentialJsonMeta = const VerificationMeta(
    'credentialJson',
  );
  @override
  late final GeneratedColumn<String> credentialJson = GeneratedColumn<String>(
    'credential_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    type,
    username,
    remark,
    fingerprint,
    credentialJson,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vault_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<VaultRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    }
    if (data.containsKey('remark')) {
      context.handle(
        _remarkMeta,
        remark.isAcceptableOrUnknown(data['remark']!, _remarkMeta),
      );
    }
    if (data.containsKey('fingerprint')) {
      context.handle(
        _fingerprintMeta,
        fingerprint.isAcceptableOrUnknown(
          data['fingerprint']!,
          _fingerprintMeta,
        ),
      );
    }
    if (data.containsKey('credential_json')) {
      context.handle(
        _credentialJsonMeta,
        credentialJson.isAcceptableOrUnknown(
          data['credential_json']!,
          _credentialJsonMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VaultRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VaultRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      remark: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remark'],
      )!,
      fingerprint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fingerprint'],
      )!,
      credentialJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}credential_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $VaultRowsTable createAlias(String alias) {
    return $VaultRowsTable(attachedDatabase, alias);
  }
}

class VaultRow extends DataClass implements Insertable<VaultRow> {
  final String id;
  final String name;
  final String type;
  final String username;
  final String remark;
  final String fingerprint;
  final String credentialJson;
  final String createdAt;
  final String updatedAt;
  const VaultRow({
    required this.id,
    required this.name,
    required this.type,
    required this.username,
    required this.remark,
    required this.fingerprint,
    required this.credentialJson,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    map['username'] = Variable<String>(username);
    map['remark'] = Variable<String>(remark);
    map['fingerprint'] = Variable<String>(fingerprint);
    map['credential_json'] = Variable<String>(credentialJson);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  VaultRowsCompanion toCompanion(bool nullToAbsent) {
    return VaultRowsCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
      username: Value(username),
      remark: Value(remark),
      fingerprint: Value(fingerprint),
      credentialJson: Value(credentialJson),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory VaultRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VaultRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      username: serializer.fromJson<String>(json['username']),
      remark: serializer.fromJson<String>(json['remark']),
      fingerprint: serializer.fromJson<String>(json['fingerprint']),
      credentialJson: serializer.fromJson<String>(json['credentialJson']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'username': serializer.toJson<String>(username),
      'remark': serializer.toJson<String>(remark),
      'fingerprint': serializer.toJson<String>(fingerprint),
      'credentialJson': serializer.toJson<String>(credentialJson),
      'createdAt': serializer.toJson<String>(createdAt),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  VaultRow copyWith({
    String? id,
    String? name,
    String? type,
    String? username,
    String? remark,
    String? fingerprint,
    String? credentialJson,
    String? createdAt,
    String? updatedAt,
  }) => VaultRow(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    username: username ?? this.username,
    remark: remark ?? this.remark,
    fingerprint: fingerprint ?? this.fingerprint,
    credentialJson: credentialJson ?? this.credentialJson,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  VaultRow copyWithCompanion(VaultRowsCompanion data) {
    return VaultRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      username: data.username.present ? data.username.value : this.username,
      remark: data.remark.present ? data.remark.value : this.remark,
      fingerprint: data.fingerprint.present
          ? data.fingerprint.value
          : this.fingerprint,
      credentialJson: data.credentialJson.present
          ? data.credentialJson.value
          : this.credentialJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VaultRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('username: $username, ')
          ..write('remark: $remark, ')
          ..write('fingerprint: $fingerprint, ')
          ..write('credentialJson: $credentialJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    username,
    remark,
    fingerprint,
    credentialJson,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VaultRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.username == this.username &&
          other.remark == this.remark &&
          other.fingerprint == this.fingerprint &&
          other.credentialJson == this.credentialJson &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class VaultRowsCompanion extends UpdateCompanion<VaultRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> type;
  final Value<String> username;
  final Value<String> remark;
  final Value<String> fingerprint;
  final Value<String> credentialJson;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const VaultRowsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.username = const Value.absent(),
    this.remark = const Value.absent(),
    this.fingerprint = const Value.absent(),
    this.credentialJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VaultRowsCompanion.insert({
    required String id,
    required String name,
    required String type,
    this.username = const Value.absent(),
    this.remark = const Value.absent(),
    this.fingerprint = const Value.absent(),
    this.credentialJson = const Value.absent(),
    required String createdAt,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       type = Value(type),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<VaultRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? username,
    Expression<String>? remark,
    Expression<String>? fingerprint,
    Expression<String>? credentialJson,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (username != null) 'username': username,
      if (remark != null) 'remark': remark,
      if (fingerprint != null) 'fingerprint': fingerprint,
      if (credentialJson != null) 'credential_json': credentialJson,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VaultRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? type,
    Value<String>? username,
    Value<String>? remark,
    Value<String>? fingerprint,
    Value<String>? credentialJson,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return VaultRowsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      username: username ?? this.username,
      remark: remark ?? this.remark,
      fingerprint: fingerprint ?? this.fingerprint,
      credentialJson: credentialJson ?? this.credentialJson,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (remark.present) {
      map['remark'] = Variable<String>(remark.value);
    }
    if (fingerprint.present) {
      map['fingerprint'] = Variable<String>(fingerprint.value);
    }
    if (credentialJson.present) {
      map['credential_json'] = Variable<String>(credentialJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VaultRowsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('username: $username, ')
          ..write('remark: $remark, ')
          ..write('fingerprint: $fingerprint, ')
          ..write('credentialJson: $credentialJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProfileRowsTable extends ProfileRows
    with TableInfo<$ProfileRowsTable, ProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfileRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hostMeta = const VerificationMeta('host');
  @override
  late final GeneratedColumn<String> host = GeneratedColumn<String>(
    'host',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _portMeta = const VerificationMeta('port');
  @override
  late final GeneratedColumn<int> port = GeneratedColumn<int>(
    'port',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authTypeMeta = const VerificationMeta(
    'authType',
  );
  @override
  late final GeneratedColumn<String> authType = GeneratedColumn<String>(
    'auth_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _vaultIdMeta = const VerificationMeta(
    'vaultId',
  );
  @override
  late final GeneratedColumn<String> vaultId = GeneratedColumn<String>(
    'vault_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inlineCredentialJsonMeta =
      const VerificationMeta('inlineCredentialJson');
  @override
  late final GeneratedColumn<String> inlineCredentialJson =
      GeneratedColumn<String>(
        'inline_credential_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _proxyPasswordMeta = const VerificationMeta(
    'proxyPassword',
  );
  @override
  late final GeneratedColumn<String> proxyPassword = GeneratedColumn<String>(
    'proxy_password',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagsJsonMeta = const VerificationMeta(
    'tagsJson',
  );
  @override
  late final GeneratedColumn<String> tagsJson = GeneratedColumn<String>(
    'tags_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _optionsMeta = const VerificationMeta(
    'options',
  );
  @override
  late final GeneratedColumn<String> options = GeneratedColumn<String>(
    'options',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    host,
    port,
    username,
    authType,
    icon,
    vaultId,
    inlineCredentialJson,
    proxyPassword,
    groupId,
    tagsJson,
    options,
    note,
    sortOrder,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profile_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('host')) {
      context.handle(
        _hostMeta,
        host.isAcceptableOrUnknown(data['host']!, _hostMeta),
      );
    } else if (isInserting) {
      context.missing(_hostMeta);
    }
    if (data.containsKey('port')) {
      context.handle(
        _portMeta,
        port.isAcceptableOrUnknown(data['port']!, _portMeta),
      );
    } else if (isInserting) {
      context.missing(_portMeta);
    }
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    } else if (isInserting) {
      context.missing(_usernameMeta);
    }
    if (data.containsKey('auth_type')) {
      context.handle(
        _authTypeMeta,
        authType.isAcceptableOrUnknown(data['auth_type']!, _authTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_authTypeMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('vault_id')) {
      context.handle(
        _vaultIdMeta,
        vaultId.isAcceptableOrUnknown(data['vault_id']!, _vaultIdMeta),
      );
    }
    if (data.containsKey('inline_credential_json')) {
      context.handle(
        _inlineCredentialJsonMeta,
        inlineCredentialJson.isAcceptableOrUnknown(
          data['inline_credential_json']!,
          _inlineCredentialJsonMeta,
        ),
      );
    }
    if (data.containsKey('proxy_password')) {
      context.handle(
        _proxyPasswordMeta,
        proxyPassword.isAcceptableOrUnknown(
          data['proxy_password']!,
          _proxyPasswordMeta,
        ),
      );
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    }
    if (data.containsKey('tags_json')) {
      context.handle(
        _tagsJsonMeta,
        tagsJson.isAcceptableOrUnknown(data['tags_json']!, _tagsJsonMeta),
      );
    }
    if (data.containsKey('options')) {
      context.handle(
        _optionsMeta,
        options.isAcceptableOrUnknown(data['options']!, _optionsMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProfileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      host: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host'],
      )!,
      port: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}port'],
      )!,
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      authType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}auth_type'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      vaultId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vault_id'],
      ),
      inlineCredentialJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inline_credential_json'],
      ),
      proxyPassword: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}proxy_password'],
      ),
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      ),
      tagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags_json'],
      )!,
      options: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}options'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ProfileRowsTable createAlias(String alias) {
    return $ProfileRowsTable(attachedDatabase, alias);
  }
}

class ProfileRow extends DataClass implements Insertable<ProfileRow> {
  final String id;
  final String name;
  final String host;
  final int port;
  final String username;
  final String authType;
  final String? icon;
  final String? vaultId;
  final String? inlineCredentialJson;
  final String? proxyPassword;
  final String? groupId;
  final String tagsJson;
  final String options;
  final String note;
  final int sortOrder;
  final String createdAt;
  final String updatedAt;
  const ProfileRow({
    required this.id,
    required this.name,
    required this.host,
    required this.port,
    required this.username,
    required this.authType,
    this.icon,
    this.vaultId,
    this.inlineCredentialJson,
    this.proxyPassword,
    this.groupId,
    required this.tagsJson,
    required this.options,
    required this.note,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['host'] = Variable<String>(host);
    map['port'] = Variable<int>(port);
    map['username'] = Variable<String>(username);
    map['auth_type'] = Variable<String>(authType);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || vaultId != null) {
      map['vault_id'] = Variable<String>(vaultId);
    }
    if (!nullToAbsent || inlineCredentialJson != null) {
      map['inline_credential_json'] = Variable<String>(inlineCredentialJson);
    }
    if (!nullToAbsent || proxyPassword != null) {
      map['proxy_password'] = Variable<String>(proxyPassword);
    }
    if (!nullToAbsent || groupId != null) {
      map['group_id'] = Variable<String>(groupId);
    }
    map['tags_json'] = Variable<String>(tagsJson);
    map['options'] = Variable<String>(options);
    map['note'] = Variable<String>(note);
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  ProfileRowsCompanion toCompanion(bool nullToAbsent) {
    return ProfileRowsCompanion(
      id: Value(id),
      name: Value(name),
      host: Value(host),
      port: Value(port),
      username: Value(username),
      authType: Value(authType),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      vaultId: vaultId == null && nullToAbsent
          ? const Value.absent()
          : Value(vaultId),
      inlineCredentialJson: inlineCredentialJson == null && nullToAbsent
          ? const Value.absent()
          : Value(inlineCredentialJson),
      proxyPassword: proxyPassword == null && nullToAbsent
          ? const Value.absent()
          : Value(proxyPassword),
      groupId: groupId == null && nullToAbsent
          ? const Value.absent()
          : Value(groupId),
      tagsJson: Value(tagsJson),
      options: Value(options),
      note: Value(note),
      sortOrder: Value(sortOrder),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProfileRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      host: serializer.fromJson<String>(json['host']),
      port: serializer.fromJson<int>(json['port']),
      username: serializer.fromJson<String>(json['username']),
      authType: serializer.fromJson<String>(json['authType']),
      icon: serializer.fromJson<String?>(json['icon']),
      vaultId: serializer.fromJson<String?>(json['vaultId']),
      inlineCredentialJson: serializer.fromJson<String?>(
        json['inlineCredentialJson'],
      ),
      proxyPassword: serializer.fromJson<String?>(json['proxyPassword']),
      groupId: serializer.fromJson<String?>(json['groupId']),
      tagsJson: serializer.fromJson<String>(json['tagsJson']),
      options: serializer.fromJson<String>(json['options']),
      note: serializer.fromJson<String>(json['note']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'host': serializer.toJson<String>(host),
      'port': serializer.toJson<int>(port),
      'username': serializer.toJson<String>(username),
      'authType': serializer.toJson<String>(authType),
      'icon': serializer.toJson<String?>(icon),
      'vaultId': serializer.toJson<String?>(vaultId),
      'inlineCredentialJson': serializer.toJson<String?>(inlineCredentialJson),
      'proxyPassword': serializer.toJson<String?>(proxyPassword),
      'groupId': serializer.toJson<String?>(groupId),
      'tagsJson': serializer.toJson<String>(tagsJson),
      'options': serializer.toJson<String>(options),
      'note': serializer.toJson<String>(note),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<String>(createdAt),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  ProfileRow copyWith({
    String? id,
    String? name,
    String? host,
    int? port,
    String? username,
    String? authType,
    Value<String?> icon = const Value.absent(),
    Value<String?> vaultId = const Value.absent(),
    Value<String?> inlineCredentialJson = const Value.absent(),
    Value<String?> proxyPassword = const Value.absent(),
    Value<String?> groupId = const Value.absent(),
    String? tagsJson,
    String? options,
    String? note,
    int? sortOrder,
    String? createdAt,
    String? updatedAt,
  }) => ProfileRow(
    id: id ?? this.id,
    name: name ?? this.name,
    host: host ?? this.host,
    port: port ?? this.port,
    username: username ?? this.username,
    authType: authType ?? this.authType,
    icon: icon.present ? icon.value : this.icon,
    vaultId: vaultId.present ? vaultId.value : this.vaultId,
    inlineCredentialJson: inlineCredentialJson.present
        ? inlineCredentialJson.value
        : this.inlineCredentialJson,
    proxyPassword: proxyPassword.present
        ? proxyPassword.value
        : this.proxyPassword,
    groupId: groupId.present ? groupId.value : this.groupId,
    tagsJson: tagsJson ?? this.tagsJson,
    options: options ?? this.options,
    note: note ?? this.note,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ProfileRow copyWithCompanion(ProfileRowsCompanion data) {
    return ProfileRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      host: data.host.present ? data.host.value : this.host,
      port: data.port.present ? data.port.value : this.port,
      username: data.username.present ? data.username.value : this.username,
      authType: data.authType.present ? data.authType.value : this.authType,
      icon: data.icon.present ? data.icon.value : this.icon,
      vaultId: data.vaultId.present ? data.vaultId.value : this.vaultId,
      inlineCredentialJson: data.inlineCredentialJson.present
          ? data.inlineCredentialJson.value
          : this.inlineCredentialJson,
      proxyPassword: data.proxyPassword.present
          ? data.proxyPassword.value
          : this.proxyPassword,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      tagsJson: data.tagsJson.present ? data.tagsJson.value : this.tagsJson,
      options: data.options.present ? data.options.value : this.options,
      note: data.note.present ? data.note.value : this.note,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProfileRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('host: $host, ')
          ..write('port: $port, ')
          ..write('username: $username, ')
          ..write('authType: $authType, ')
          ..write('icon: $icon, ')
          ..write('vaultId: $vaultId, ')
          ..write('inlineCredentialJson: $inlineCredentialJson, ')
          ..write('proxyPassword: $proxyPassword, ')
          ..write('groupId: $groupId, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('options: $options, ')
          ..write('note: $note, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    host,
    port,
    username,
    authType,
    icon,
    vaultId,
    inlineCredentialJson,
    proxyPassword,
    groupId,
    tagsJson,
    options,
    note,
    sortOrder,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProfileRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.host == this.host &&
          other.port == this.port &&
          other.username == this.username &&
          other.authType == this.authType &&
          other.icon == this.icon &&
          other.vaultId == this.vaultId &&
          other.inlineCredentialJson == this.inlineCredentialJson &&
          other.proxyPassword == this.proxyPassword &&
          other.groupId == this.groupId &&
          other.tagsJson == this.tagsJson &&
          other.options == this.options &&
          other.note == this.note &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ProfileRowsCompanion extends UpdateCompanion<ProfileRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> host;
  final Value<int> port;
  final Value<String> username;
  final Value<String> authType;
  final Value<String?> icon;
  final Value<String?> vaultId;
  final Value<String?> inlineCredentialJson;
  final Value<String?> proxyPassword;
  final Value<String?> groupId;
  final Value<String> tagsJson;
  final Value<String> options;
  final Value<String> note;
  final Value<int> sortOrder;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const ProfileRowsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.host = const Value.absent(),
    this.port = const Value.absent(),
    this.username = const Value.absent(),
    this.authType = const Value.absent(),
    this.icon = const Value.absent(),
    this.vaultId = const Value.absent(),
    this.inlineCredentialJson = const Value.absent(),
    this.proxyPassword = const Value.absent(),
    this.groupId = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.options = const Value.absent(),
    this.note = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProfileRowsCompanion.insert({
    required String id,
    required String name,
    required String host,
    required int port,
    required String username,
    required String authType,
    this.icon = const Value.absent(),
    this.vaultId = const Value.absent(),
    this.inlineCredentialJson = const Value.absent(),
    this.proxyPassword = const Value.absent(),
    this.groupId = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.options = const Value.absent(),
    this.note = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required String createdAt,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       host = Value(host),
       port = Value(port),
       username = Value(username),
       authType = Value(authType),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ProfileRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? host,
    Expression<int>? port,
    Expression<String>? username,
    Expression<String>? authType,
    Expression<String>? icon,
    Expression<String>? vaultId,
    Expression<String>? inlineCredentialJson,
    Expression<String>? proxyPassword,
    Expression<String>? groupId,
    Expression<String>? tagsJson,
    Expression<String>? options,
    Expression<String>? note,
    Expression<int>? sortOrder,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (host != null) 'host': host,
      if (port != null) 'port': port,
      if (username != null) 'username': username,
      if (authType != null) 'auth_type': authType,
      if (icon != null) 'icon': icon,
      if (vaultId != null) 'vault_id': vaultId,
      if (inlineCredentialJson != null)
        'inline_credential_json': inlineCredentialJson,
      if (proxyPassword != null) 'proxy_password': proxyPassword,
      if (groupId != null) 'group_id': groupId,
      if (tagsJson != null) 'tags_json': tagsJson,
      if (options != null) 'options': options,
      if (note != null) 'note': note,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProfileRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? host,
    Value<int>? port,
    Value<String>? username,
    Value<String>? authType,
    Value<String?>? icon,
    Value<String?>? vaultId,
    Value<String?>? inlineCredentialJson,
    Value<String?>? proxyPassword,
    Value<String?>? groupId,
    Value<String>? tagsJson,
    Value<String>? options,
    Value<String>? note,
    Value<int>? sortOrder,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return ProfileRowsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      host: host ?? this.host,
      port: port ?? this.port,
      username: username ?? this.username,
      authType: authType ?? this.authType,
      icon: icon ?? this.icon,
      vaultId: vaultId ?? this.vaultId,
      inlineCredentialJson: inlineCredentialJson ?? this.inlineCredentialJson,
      proxyPassword: proxyPassword ?? this.proxyPassword,
      groupId: groupId ?? this.groupId,
      tagsJson: tagsJson ?? this.tagsJson,
      options: options ?? this.options,
      note: note ?? this.note,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (host.present) {
      map['host'] = Variable<String>(host.value);
    }
    if (port.present) {
      map['port'] = Variable<int>(port.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (authType.present) {
      map['auth_type'] = Variable<String>(authType.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (vaultId.present) {
      map['vault_id'] = Variable<String>(vaultId.value);
    }
    if (inlineCredentialJson.present) {
      map['inline_credential_json'] = Variable<String>(
        inlineCredentialJson.value,
      );
    }
    if (proxyPassword.present) {
      map['proxy_password'] = Variable<String>(proxyPassword.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (tagsJson.present) {
      map['tags_json'] = Variable<String>(tagsJson.value);
    }
    if (options.present) {
      map['options'] = Variable<String>(options.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfileRowsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('host: $host, ')
          ..write('port: $port, ')
          ..write('username: $username, ')
          ..write('authType: $authType, ')
          ..write('icon: $icon, ')
          ..write('vaultId: $vaultId, ')
          ..write('inlineCredentialJson: $inlineCredentialJson, ')
          ..write('proxyPassword: $proxyPassword, ')
          ..write('groupId: $groupId, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('options: $options, ')
          ..write('note: $note, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SnippetRowsTable extends SnippetRows
    with TableInfo<$SnippetRowsTable, SnippetRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SnippetRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _tagsJsonMeta = const VerificationMeta(
    'tagsJson',
  );
  @override
  late final GeneratedColumn<String> tagsJson = GeneratedColumn<String>(
    'tags_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _isGlobalMeta = const VerificationMeta(
    'isGlobal',
  );
  @override
  late final GeneratedColumn<bool> isGlobal = GeneratedColumn<bool>(
    'is_global',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_global" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    content,
    description,
    tagsJson,
    isGlobal,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'snippet_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<SnippetRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('tags_json')) {
      context.handle(
        _tagsJsonMeta,
        tagsJson.isAcceptableOrUnknown(data['tags_json']!, _tagsJsonMeta),
      );
    }
    if (data.containsKey('is_global')) {
      context.handle(
        _isGlobalMeta,
        isGlobal.isAcceptableOrUnknown(data['is_global']!, _isGlobalMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SnippetRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SnippetRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      tagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags_json'],
      )!,
      isGlobal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_global'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SnippetRowsTable createAlias(String alias) {
    return $SnippetRowsTable(attachedDatabase, alias);
  }
}

class SnippetRow extends DataClass implements Insertable<SnippetRow> {
  final String id;
  final String name;
  final String content;
  final String description;
  final String tagsJson;
  final bool isGlobal;
  final String createdAt;
  final String updatedAt;
  const SnippetRow({
    required this.id,
    required this.name,
    required this.content,
    required this.description,
    required this.tagsJson,
    required this.isGlobal,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['content'] = Variable<String>(content);
    map['description'] = Variable<String>(description);
    map['tags_json'] = Variable<String>(tagsJson);
    map['is_global'] = Variable<bool>(isGlobal);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  SnippetRowsCompanion toCompanion(bool nullToAbsent) {
    return SnippetRowsCompanion(
      id: Value(id),
      name: Value(name),
      content: Value(content),
      description: Value(description),
      tagsJson: Value(tagsJson),
      isGlobal: Value(isGlobal),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory SnippetRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SnippetRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      content: serializer.fromJson<String>(json['content']),
      description: serializer.fromJson<String>(json['description']),
      tagsJson: serializer.fromJson<String>(json['tagsJson']),
      isGlobal: serializer.fromJson<bool>(json['isGlobal']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'content': serializer.toJson<String>(content),
      'description': serializer.toJson<String>(description),
      'tagsJson': serializer.toJson<String>(tagsJson),
      'isGlobal': serializer.toJson<bool>(isGlobal),
      'createdAt': serializer.toJson<String>(createdAt),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  SnippetRow copyWith({
    String? id,
    String? name,
    String? content,
    String? description,
    String? tagsJson,
    bool? isGlobal,
    String? createdAt,
    String? updatedAt,
  }) => SnippetRow(
    id: id ?? this.id,
    name: name ?? this.name,
    content: content ?? this.content,
    description: description ?? this.description,
    tagsJson: tagsJson ?? this.tagsJson,
    isGlobal: isGlobal ?? this.isGlobal,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SnippetRow copyWithCompanion(SnippetRowsCompanion data) {
    return SnippetRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      content: data.content.present ? data.content.value : this.content,
      description: data.description.present
          ? data.description.value
          : this.description,
      tagsJson: data.tagsJson.present ? data.tagsJson.value : this.tagsJson,
      isGlobal: data.isGlobal.present ? data.isGlobal.value : this.isGlobal,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SnippetRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('content: $content, ')
          ..write('description: $description, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('isGlobal: $isGlobal, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    content,
    description,
    tagsJson,
    isGlobal,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SnippetRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.content == this.content &&
          other.description == this.description &&
          other.tagsJson == this.tagsJson &&
          other.isGlobal == this.isGlobal &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class SnippetRowsCompanion extends UpdateCompanion<SnippetRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> content;
  final Value<String> description;
  final Value<String> tagsJson;
  final Value<bool> isGlobal;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const SnippetRowsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.content = const Value.absent(),
    this.description = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.isGlobal = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SnippetRowsCompanion.insert({
    required String id,
    required String name,
    required String content,
    this.description = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.isGlobal = const Value.absent(),
    required String createdAt,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       content = Value(content),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<SnippetRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? content,
    Expression<String>? description,
    Expression<String>? tagsJson,
    Expression<bool>? isGlobal,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (content != null) 'content': content,
      if (description != null) 'description': description,
      if (tagsJson != null) 'tags_json': tagsJson,
      if (isGlobal != null) 'is_global': isGlobal,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SnippetRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? content,
    Value<String>? description,
    Value<String>? tagsJson,
    Value<bool>? isGlobal,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return SnippetRowsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      content: content ?? this.content,
      description: description ?? this.description,
      tagsJson: tagsJson ?? this.tagsJson,
      isGlobal: isGlobal ?? this.isGlobal,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (tagsJson.present) {
      map['tags_json'] = Variable<String>(tagsJson.value);
    }
    if (isGlobal.present) {
      map['is_global'] = Variable<bool>(isGlobal.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SnippetRowsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('content: $content, ')
          ..write('description: $description, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('isGlobal: $isGlobal, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncMetaRowsTable extends SyncMetaRows
    with TableInfo<$SyncMetaRowsTable, SyncMetaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncMetaRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cursorMeta = const VerificationMeta('cursor');
  @override
  late final GeneratedColumn<int> cursor = GeneratedColumn<int>(
    'cursor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _epochMeta = const VerificationMeta('epoch');
  @override
  late final GeneratedColumn<int> epoch = GeneratedColumn<int>(
    'epoch',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _initializedMeta = const VerificationMeta(
    'initialized',
  );
  @override
  late final GeneratedColumn<bool> initialized = GeneratedColumn<bool>(
    'initialized',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("initialized" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _generationMeta = const VerificationMeta(
    'generation',
  );
  @override
  late final GeneratedColumn<int> generation = GeneratedColumn<int>(
    'generation',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deviceId,
    userId,
    cursor,
    epoch,
    initialized,
    generation,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_meta_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncMetaRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('cursor')) {
      context.handle(
        _cursorMeta,
        cursor.isAcceptableOrUnknown(data['cursor']!, _cursorMeta),
      );
    }
    if (data.containsKey('epoch')) {
      context.handle(
        _epochMeta,
        epoch.isAcceptableOrUnknown(data['epoch']!, _epochMeta),
      );
    }
    if (data.containsKey('initialized')) {
      context.handle(
        _initializedMeta,
        initialized.isAcceptableOrUnknown(
          data['initialized']!,
          _initializedMeta,
        ),
      );
    }
    if (data.containsKey('generation')) {
      context.handle(
        _generationMeta,
        generation.isAcceptableOrUnknown(data['generation']!, _generationMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncMetaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncMetaRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      cursor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cursor'],
      )!,
      epoch: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}epoch'],
      )!,
      initialized: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}initialized'],
      )!,
      generation: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}generation'],
      )!,
    );
  }

  @override
  $SyncMetaRowsTable createAlias(String alias) {
    return $SyncMetaRowsTable(attachedDatabase, alias);
  }
}

class SyncMetaRow extends DataClass implements Insertable<SyncMetaRow> {
  final int id;
  final String deviceId;
  final String? userId;
  final int cursor;
  final int epoch;
  final bool initialized;
  final int generation;
  const SyncMetaRow({
    required this.id,
    required this.deviceId,
    this.userId,
    required this.cursor,
    required this.epoch,
    required this.initialized,
    required this.generation,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['device_id'] = Variable<String>(deviceId);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['cursor'] = Variable<int>(cursor);
    map['epoch'] = Variable<int>(epoch);
    map['initialized'] = Variable<bool>(initialized);
    map['generation'] = Variable<int>(generation);
    return map;
  }

  SyncMetaRowsCompanion toCompanion(bool nullToAbsent) {
    return SyncMetaRowsCompanion(
      id: Value(id),
      deviceId: Value(deviceId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      cursor: Value(cursor),
      epoch: Value(epoch),
      initialized: Value(initialized),
      generation: Value(generation),
    );
  }

  factory SyncMetaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncMetaRow(
      id: serializer.fromJson<int>(json['id']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      userId: serializer.fromJson<String?>(json['userId']),
      cursor: serializer.fromJson<int>(json['cursor']),
      epoch: serializer.fromJson<int>(json['epoch']),
      initialized: serializer.fromJson<bool>(json['initialized']),
      generation: serializer.fromJson<int>(json['generation']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'deviceId': serializer.toJson<String>(deviceId),
      'userId': serializer.toJson<String?>(userId),
      'cursor': serializer.toJson<int>(cursor),
      'epoch': serializer.toJson<int>(epoch),
      'initialized': serializer.toJson<bool>(initialized),
      'generation': serializer.toJson<int>(generation),
    };
  }

  SyncMetaRow copyWith({
    int? id,
    String? deviceId,
    Value<String?> userId = const Value.absent(),
    int? cursor,
    int? epoch,
    bool? initialized,
    int? generation,
  }) => SyncMetaRow(
    id: id ?? this.id,
    deviceId: deviceId ?? this.deviceId,
    userId: userId.present ? userId.value : this.userId,
    cursor: cursor ?? this.cursor,
    epoch: epoch ?? this.epoch,
    initialized: initialized ?? this.initialized,
    generation: generation ?? this.generation,
  );
  SyncMetaRow copyWithCompanion(SyncMetaRowsCompanion data) {
    return SyncMetaRow(
      id: data.id.present ? data.id.value : this.id,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      userId: data.userId.present ? data.userId.value : this.userId,
      cursor: data.cursor.present ? data.cursor.value : this.cursor,
      epoch: data.epoch.present ? data.epoch.value : this.epoch,
      initialized: data.initialized.present
          ? data.initialized.value
          : this.initialized,
      generation: data.generation.present
          ? data.generation.value
          : this.generation,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetaRow(')
          ..write('id: $id, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('cursor: $cursor, ')
          ..write('epoch: $epoch, ')
          ..write('initialized: $initialized, ')
          ..write('generation: $generation')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, deviceId, userId, cursor, epoch, initialized, generation);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncMetaRow &&
          other.id == this.id &&
          other.deviceId == this.deviceId &&
          other.userId == this.userId &&
          other.cursor == this.cursor &&
          other.epoch == this.epoch &&
          other.initialized == this.initialized &&
          other.generation == this.generation);
}

class SyncMetaRowsCompanion extends UpdateCompanion<SyncMetaRow> {
  final Value<int> id;
  final Value<String> deviceId;
  final Value<String?> userId;
  final Value<int> cursor;
  final Value<int> epoch;
  final Value<bool> initialized;
  final Value<int> generation;
  const SyncMetaRowsCompanion({
    this.id = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.userId = const Value.absent(),
    this.cursor = const Value.absent(),
    this.epoch = const Value.absent(),
    this.initialized = const Value.absent(),
    this.generation = const Value.absent(),
  });
  SyncMetaRowsCompanion.insert({
    this.id = const Value.absent(),
    required String deviceId,
    this.userId = const Value.absent(),
    this.cursor = const Value.absent(),
    this.epoch = const Value.absent(),
    this.initialized = const Value.absent(),
    this.generation = const Value.absent(),
  }) : deviceId = Value(deviceId);
  static Insertable<SyncMetaRow> custom({
    Expression<int>? id,
    Expression<String>? deviceId,
    Expression<String>? userId,
    Expression<int>? cursor,
    Expression<int>? epoch,
    Expression<bool>? initialized,
    Expression<int>? generation,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deviceId != null) 'device_id': deviceId,
      if (userId != null) 'user_id': userId,
      if (cursor != null) 'cursor': cursor,
      if (epoch != null) 'epoch': epoch,
      if (initialized != null) 'initialized': initialized,
      if (generation != null) 'generation': generation,
    });
  }

  SyncMetaRowsCompanion copyWith({
    Value<int>? id,
    Value<String>? deviceId,
    Value<String?>? userId,
    Value<int>? cursor,
    Value<int>? epoch,
    Value<bool>? initialized,
    Value<int>? generation,
  }) {
    return SyncMetaRowsCompanion(
      id: id ?? this.id,
      deviceId: deviceId ?? this.deviceId,
      userId: userId ?? this.userId,
      cursor: cursor ?? this.cursor,
      epoch: epoch ?? this.epoch,
      initialized: initialized ?? this.initialized,
      generation: generation ?? this.generation,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (cursor.present) {
      map['cursor'] = Variable<int>(cursor.value);
    }
    if (epoch.present) {
      map['epoch'] = Variable<int>(epoch.value);
    }
    if (initialized.present) {
      map['initialized'] = Variable<bool>(initialized.value);
    }
    if (generation.present) {
      map['generation'] = Variable<int>(generation.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetaRowsCompanion(')
          ..write('id: $id, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('cursor: $cursor, ')
          ..write('epoch: $epoch, ')
          ..write('initialized: $initialized, ')
          ..write('generation: $generation')
          ..write(')'))
        .toString();
  }
}

class $SyncShadowRowsTable extends SyncShadowRows
    with TableInfo<$SyncShadowRowsTable, SyncShadowRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncShadowRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemTypeMeta = const VerificationMeta(
    'itemType',
  );
  @override
  late final GeneratedColumn<String> itemType = GeneratedColumn<String>(
    'item_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _generationMeta = const VerificationMeta(
    'generation',
  );
  @override
  late final GeneratedColumn<int> generation = GeneratedColumn<int>(
    'generation',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
  );
  static const VerificationMeta _epochMeta = const VerificationMeta('epoch');
  @override
  late final GeneratedColumn<int> epoch = GeneratedColumn<int>(
    'epoch',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _portableJsonMeta = const VerificationMeta(
    'portableJson',
  );
  @override
  late final GeneratedColumn<String> portableJson = GeneratedColumn<String>(
    'portable_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    itemType,
    itemId,
    revision,
    generation,
    deleted,
    epoch,
    portableJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_shadow_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncShadowRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_type')) {
      context.handle(
        _itemTypeMeta,
        itemType.isAcceptableOrUnknown(data['item_type']!, _itemTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_itemTypeMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('generation')) {
      context.handle(
        _generationMeta,
        generation.isAcceptableOrUnknown(data['generation']!, _generationMeta),
      );
    } else if (isInserting) {
      context.missing(_generationMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    } else if (isInserting) {
      context.missing(_deletedMeta);
    }
    if (data.containsKey('epoch')) {
      context.handle(
        _epochMeta,
        epoch.isAcceptableOrUnknown(data['epoch']!, _epochMeta),
      );
    } else if (isInserting) {
      context.missing(_epochMeta);
    }
    if (data.containsKey('portable_json')) {
      context.handle(
        _portableJsonMeta,
        portableJson.isAcceptableOrUnknown(
          data['portable_json']!,
          _portableJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_portableJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemType, itemId};
  @override
  SyncShadowRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncShadowRow(
      itemType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_type'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      generation: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}generation'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      epoch: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}epoch'],
      )!,
      portableJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}portable_json'],
      )!,
    );
  }

  @override
  $SyncShadowRowsTable createAlias(String alias) {
    return $SyncShadowRowsTable(attachedDatabase, alias);
  }
}

class SyncShadowRow extends DataClass implements Insertable<SyncShadowRow> {
  final String itemType;
  final String itemId;
  final int revision;
  final int generation;
  final bool deleted;
  final int epoch;
  final String portableJson;
  const SyncShadowRow({
    required this.itemType,
    required this.itemId,
    required this.revision,
    required this.generation,
    required this.deleted,
    required this.epoch,
    required this.portableJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_type'] = Variable<String>(itemType);
    map['item_id'] = Variable<String>(itemId);
    map['revision'] = Variable<int>(revision);
    map['generation'] = Variable<int>(generation);
    map['deleted'] = Variable<bool>(deleted);
    map['epoch'] = Variable<int>(epoch);
    map['portable_json'] = Variable<String>(portableJson);
    return map;
  }

  SyncShadowRowsCompanion toCompanion(bool nullToAbsent) {
    return SyncShadowRowsCompanion(
      itemType: Value(itemType),
      itemId: Value(itemId),
      revision: Value(revision),
      generation: Value(generation),
      deleted: Value(deleted),
      epoch: Value(epoch),
      portableJson: Value(portableJson),
    );
  }

  factory SyncShadowRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncShadowRow(
      itemType: serializer.fromJson<String>(json['itemType']),
      itemId: serializer.fromJson<String>(json['itemId']),
      revision: serializer.fromJson<int>(json['revision']),
      generation: serializer.fromJson<int>(json['generation']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      epoch: serializer.fromJson<int>(json['epoch']),
      portableJson: serializer.fromJson<String>(json['portableJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'itemType': serializer.toJson<String>(itemType),
      'itemId': serializer.toJson<String>(itemId),
      'revision': serializer.toJson<int>(revision),
      'generation': serializer.toJson<int>(generation),
      'deleted': serializer.toJson<bool>(deleted),
      'epoch': serializer.toJson<int>(epoch),
      'portableJson': serializer.toJson<String>(portableJson),
    };
  }

  SyncShadowRow copyWith({
    String? itemType,
    String? itemId,
    int? revision,
    int? generation,
    bool? deleted,
    int? epoch,
    String? portableJson,
  }) => SyncShadowRow(
    itemType: itemType ?? this.itemType,
    itemId: itemId ?? this.itemId,
    revision: revision ?? this.revision,
    generation: generation ?? this.generation,
    deleted: deleted ?? this.deleted,
    epoch: epoch ?? this.epoch,
    portableJson: portableJson ?? this.portableJson,
  );
  SyncShadowRow copyWithCompanion(SyncShadowRowsCompanion data) {
    return SyncShadowRow(
      itemType: data.itemType.present ? data.itemType.value : this.itemType,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      revision: data.revision.present ? data.revision.value : this.revision,
      generation: data.generation.present
          ? data.generation.value
          : this.generation,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      epoch: data.epoch.present ? data.epoch.value : this.epoch,
      portableJson: data.portableJson.present
          ? data.portableJson.value
          : this.portableJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncShadowRow(')
          ..write('itemType: $itemType, ')
          ..write('itemId: $itemId, ')
          ..write('revision: $revision, ')
          ..write('generation: $generation, ')
          ..write('deleted: $deleted, ')
          ..write('epoch: $epoch, ')
          ..write('portableJson: $portableJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    itemType,
    itemId,
    revision,
    generation,
    deleted,
    epoch,
    portableJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncShadowRow &&
          other.itemType == this.itemType &&
          other.itemId == this.itemId &&
          other.revision == this.revision &&
          other.generation == this.generation &&
          other.deleted == this.deleted &&
          other.epoch == this.epoch &&
          other.portableJson == this.portableJson);
}

class SyncShadowRowsCompanion extends UpdateCompanion<SyncShadowRow> {
  final Value<String> itemType;
  final Value<String> itemId;
  final Value<int> revision;
  final Value<int> generation;
  final Value<bool> deleted;
  final Value<int> epoch;
  final Value<String> portableJson;
  final Value<int> rowid;
  const SyncShadowRowsCompanion({
    this.itemType = const Value.absent(),
    this.itemId = const Value.absent(),
    this.revision = const Value.absent(),
    this.generation = const Value.absent(),
    this.deleted = const Value.absent(),
    this.epoch = const Value.absent(),
    this.portableJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncShadowRowsCompanion.insert({
    required String itemType,
    required String itemId,
    required int revision,
    required int generation,
    required bool deleted,
    required int epoch,
    required String portableJson,
    this.rowid = const Value.absent(),
  }) : itemType = Value(itemType),
       itemId = Value(itemId),
       revision = Value(revision),
       generation = Value(generation),
       deleted = Value(deleted),
       epoch = Value(epoch),
       portableJson = Value(portableJson);
  static Insertable<SyncShadowRow> custom({
    Expression<String>? itemType,
    Expression<String>? itemId,
    Expression<int>? revision,
    Expression<int>? generation,
    Expression<bool>? deleted,
    Expression<int>? epoch,
    Expression<String>? portableJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemType != null) 'item_type': itemType,
      if (itemId != null) 'item_id': itemId,
      if (revision != null) 'revision': revision,
      if (generation != null) 'generation': generation,
      if (deleted != null) 'deleted': deleted,
      if (epoch != null) 'epoch': epoch,
      if (portableJson != null) 'portable_json': portableJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncShadowRowsCompanion copyWith({
    Value<String>? itemType,
    Value<String>? itemId,
    Value<int>? revision,
    Value<int>? generation,
    Value<bool>? deleted,
    Value<int>? epoch,
    Value<String>? portableJson,
    Value<int>? rowid,
  }) {
    return SyncShadowRowsCompanion(
      itemType: itemType ?? this.itemType,
      itemId: itemId ?? this.itemId,
      revision: revision ?? this.revision,
      generation: generation ?? this.generation,
      deleted: deleted ?? this.deleted,
      epoch: epoch ?? this.epoch,
      portableJson: portableJson ?? this.portableJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemType.present) {
      map['item_type'] = Variable<String>(itemType.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (generation.present) {
      map['generation'] = Variable<int>(generation.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (epoch.present) {
      map['epoch'] = Variable<int>(epoch.value);
    }
    if (portableJson.present) {
      map['portable_json'] = Variable<String>(portableJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncShadowRowsCompanion(')
          ..write('itemType: $itemType, ')
          ..write('itemId: $itemId, ')
          ..write('revision: $revision, ')
          ..write('generation: $generation, ')
          ..write('deleted: $deleted, ')
          ..write('epoch: $epoch, ')
          ..write('portableJson: $portableJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncOutboxRowsTable extends SyncOutboxRows
    with TableInfo<$SyncOutboxRowsTable, SyncOutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOutboxRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _itemTypeMeta = const VerificationMeta(
    'itemType',
  );
  @override
  late final GeneratedColumn<String> itemType = GeneratedColumn<String>(
    'item_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _generationMeta = const VerificationMeta(
    'generation',
  );
  @override
  late final GeneratedColumn<int> generation = GeneratedColumn<int>(
    'generation',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
  );
  static const VerificationMeta _portableJsonMeta = const VerificationMeta(
    'portableJson',
  );
  @override
  late final GeneratedColumn<String> portableJson = GeneratedColumn<String>(
    'portable_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _queuedAtMeta = const VerificationMeta(
    'queuedAt',
  );
  @override
  late final GeneratedColumn<DateTime> queuedAt = GeneratedColumn<DateTime>(
    'queued_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sequence,
    itemType,
    itemId,
    revision,
    generation,
    deleted,
    portableJson,
    queuedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncOutboxRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    }
    if (data.containsKey('item_type')) {
      context.handle(
        _itemTypeMeta,
        itemType.isAcceptableOrUnknown(data['item_type']!, _itemTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_itemTypeMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('generation')) {
      context.handle(
        _generationMeta,
        generation.isAcceptableOrUnknown(data['generation']!, _generationMeta),
      );
    } else if (isInserting) {
      context.missing(_generationMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    } else if (isInserting) {
      context.missing(_deletedMeta);
    }
    if (data.containsKey('portable_json')) {
      context.handle(
        _portableJsonMeta,
        portableJson.isAcceptableOrUnknown(
          data['portable_json']!,
          _portableJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_portableJsonMeta);
    }
    if (data.containsKey('queued_at')) {
      context.handle(
        _queuedAtMeta,
        queuedAt.isAcceptableOrUnknown(data['queued_at']!, _queuedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_queuedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sequence};
  @override
  SyncOutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncOutboxRow(
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      )!,
      itemType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_type'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      generation: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}generation'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      portableJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}portable_json'],
      )!,
      queuedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}queued_at'],
      )!,
    );
  }

  @override
  $SyncOutboxRowsTable createAlias(String alias) {
    return $SyncOutboxRowsTable(attachedDatabase, alias);
  }
}

class SyncOutboxRow extends DataClass implements Insertable<SyncOutboxRow> {
  final int sequence;
  final String itemType;
  final String itemId;
  final int revision;
  final int generation;
  final bool deleted;
  final String portableJson;
  final DateTime queuedAt;
  const SyncOutboxRow({
    required this.sequence,
    required this.itemType,
    required this.itemId,
    required this.revision,
    required this.generation,
    required this.deleted,
    required this.portableJson,
    required this.queuedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sequence'] = Variable<int>(sequence);
    map['item_type'] = Variable<String>(itemType);
    map['item_id'] = Variable<String>(itemId);
    map['revision'] = Variable<int>(revision);
    map['generation'] = Variable<int>(generation);
    map['deleted'] = Variable<bool>(deleted);
    map['portable_json'] = Variable<String>(portableJson);
    map['queued_at'] = Variable<DateTime>(queuedAt);
    return map;
  }

  SyncOutboxRowsCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxRowsCompanion(
      sequence: Value(sequence),
      itemType: Value(itemType),
      itemId: Value(itemId),
      revision: Value(revision),
      generation: Value(generation),
      deleted: Value(deleted),
      portableJson: Value(portableJson),
      queuedAt: Value(queuedAt),
    );
  }

  factory SyncOutboxRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncOutboxRow(
      sequence: serializer.fromJson<int>(json['sequence']),
      itemType: serializer.fromJson<String>(json['itemType']),
      itemId: serializer.fromJson<String>(json['itemId']),
      revision: serializer.fromJson<int>(json['revision']),
      generation: serializer.fromJson<int>(json['generation']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      portableJson: serializer.fromJson<String>(json['portableJson']),
      queuedAt: serializer.fromJson<DateTime>(json['queuedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sequence': serializer.toJson<int>(sequence),
      'itemType': serializer.toJson<String>(itemType),
      'itemId': serializer.toJson<String>(itemId),
      'revision': serializer.toJson<int>(revision),
      'generation': serializer.toJson<int>(generation),
      'deleted': serializer.toJson<bool>(deleted),
      'portableJson': serializer.toJson<String>(portableJson),
      'queuedAt': serializer.toJson<DateTime>(queuedAt),
    };
  }

  SyncOutboxRow copyWith({
    int? sequence,
    String? itemType,
    String? itemId,
    int? revision,
    int? generation,
    bool? deleted,
    String? portableJson,
    DateTime? queuedAt,
  }) => SyncOutboxRow(
    sequence: sequence ?? this.sequence,
    itemType: itemType ?? this.itemType,
    itemId: itemId ?? this.itemId,
    revision: revision ?? this.revision,
    generation: generation ?? this.generation,
    deleted: deleted ?? this.deleted,
    portableJson: portableJson ?? this.portableJson,
    queuedAt: queuedAt ?? this.queuedAt,
  );
  SyncOutboxRow copyWithCompanion(SyncOutboxRowsCompanion data) {
    return SyncOutboxRow(
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      itemType: data.itemType.present ? data.itemType.value : this.itemType,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      revision: data.revision.present ? data.revision.value : this.revision,
      generation: data.generation.present
          ? data.generation.value
          : this.generation,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      portableJson: data.portableJson.present
          ? data.portableJson.value
          : this.portableJson,
      queuedAt: data.queuedAt.present ? data.queuedAt.value : this.queuedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxRow(')
          ..write('sequence: $sequence, ')
          ..write('itemType: $itemType, ')
          ..write('itemId: $itemId, ')
          ..write('revision: $revision, ')
          ..write('generation: $generation, ')
          ..write('deleted: $deleted, ')
          ..write('portableJson: $portableJson, ')
          ..write('queuedAt: $queuedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sequence,
    itemType,
    itemId,
    revision,
    generation,
    deleted,
    portableJson,
    queuedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncOutboxRow &&
          other.sequence == this.sequence &&
          other.itemType == this.itemType &&
          other.itemId == this.itemId &&
          other.revision == this.revision &&
          other.generation == this.generation &&
          other.deleted == this.deleted &&
          other.portableJson == this.portableJson &&
          other.queuedAt == this.queuedAt);
}

class SyncOutboxRowsCompanion extends UpdateCompanion<SyncOutboxRow> {
  final Value<int> sequence;
  final Value<String> itemType;
  final Value<String> itemId;
  final Value<int> revision;
  final Value<int> generation;
  final Value<bool> deleted;
  final Value<String> portableJson;
  final Value<DateTime> queuedAt;
  const SyncOutboxRowsCompanion({
    this.sequence = const Value.absent(),
    this.itemType = const Value.absent(),
    this.itemId = const Value.absent(),
    this.revision = const Value.absent(),
    this.generation = const Value.absent(),
    this.deleted = const Value.absent(),
    this.portableJson = const Value.absent(),
    this.queuedAt = const Value.absent(),
  });
  SyncOutboxRowsCompanion.insert({
    this.sequence = const Value.absent(),
    required String itemType,
    required String itemId,
    required int revision,
    required int generation,
    required bool deleted,
    required String portableJson,
    required DateTime queuedAt,
  }) : itemType = Value(itemType),
       itemId = Value(itemId),
       revision = Value(revision),
       generation = Value(generation),
       deleted = Value(deleted),
       portableJson = Value(portableJson),
       queuedAt = Value(queuedAt);
  static Insertable<SyncOutboxRow> custom({
    Expression<int>? sequence,
    Expression<String>? itemType,
    Expression<String>? itemId,
    Expression<int>? revision,
    Expression<int>? generation,
    Expression<bool>? deleted,
    Expression<String>? portableJson,
    Expression<DateTime>? queuedAt,
  }) {
    return RawValuesInsertable({
      if (sequence != null) 'sequence': sequence,
      if (itemType != null) 'item_type': itemType,
      if (itemId != null) 'item_id': itemId,
      if (revision != null) 'revision': revision,
      if (generation != null) 'generation': generation,
      if (deleted != null) 'deleted': deleted,
      if (portableJson != null) 'portable_json': portableJson,
      if (queuedAt != null) 'queued_at': queuedAt,
    });
  }

  SyncOutboxRowsCompanion copyWith({
    Value<int>? sequence,
    Value<String>? itemType,
    Value<String>? itemId,
    Value<int>? revision,
    Value<int>? generation,
    Value<bool>? deleted,
    Value<String>? portableJson,
    Value<DateTime>? queuedAt,
  }) {
    return SyncOutboxRowsCompanion(
      sequence: sequence ?? this.sequence,
      itemType: itemType ?? this.itemType,
      itemId: itemId ?? this.itemId,
      revision: revision ?? this.revision,
      generation: generation ?? this.generation,
      deleted: deleted ?? this.deleted,
      portableJson: portableJson ?? this.portableJson,
      queuedAt: queuedAt ?? this.queuedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (itemType.present) {
      map['item_type'] = Variable<String>(itemType.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (generation.present) {
      map['generation'] = Variable<int>(generation.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (portableJson.present) {
      map['portable_json'] = Variable<String>(portableJson.value);
    }
    if (queuedAt.present) {
      map['queued_at'] = Variable<DateTime>(queuedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxRowsCompanion(')
          ..write('sequence: $sequence, ')
          ..write('itemType: $itemType, ')
          ..write('itemId: $itemId, ')
          ..write('revision: $revision, ')
          ..write('generation: $generation, ')
          ..write('deleted: $deleted, ')
          ..write('portableJson: $portableJson, ')
          ..write('queuedAt: $queuedAt')
          ..write(')'))
        .toString();
  }
}

class $SyncFrozenRowsTable extends SyncFrozenRows
    with TableInfo<$SyncFrozenRowsTable, SyncFrozenRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncFrozenRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _requestIdMeta = const VerificationMeta(
    'requestId',
  );
  @override
  late final GeneratedColumn<String> requestId = GeneratedColumn<String>(
    'request_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expectedSeqMeta = const VerificationMeta(
    'expectedSeq',
  );
  @override
  late final GeneratedColumn<int> expectedSeq = GeneratedColumn<int>(
    'expected_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _epochMeta = const VerificationMeta('epoch');
  @override
  late final GeneratedColumn<int> epoch = GeneratedColumn<int>(
    'epoch',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _replaceMeta = const VerificationMeta(
    'replace',
  );
  @override
  late final GeneratedColumn<bool> replace = GeneratedColumn<bool>(
    'replace',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("replace" IN (0, 1))',
    ),
  );
  static const VerificationMeta _coveredJsonMeta = const VerificationMeta(
    'coveredJson',
  );
  @override
  late final GeneratedColumn<String> coveredJson = GeneratedColumn<String>(
    'covered_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    requestId,
    body,
    expectedSeq,
    epoch,
    replace,
    coveredJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_frozen_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncFrozenRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('request_id')) {
      context.handle(
        _requestIdMeta,
        requestId.isAcceptableOrUnknown(data['request_id']!, _requestIdMeta),
      );
    } else if (isInserting) {
      context.missing(_requestIdMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('expected_seq')) {
      context.handle(
        _expectedSeqMeta,
        expectedSeq.isAcceptableOrUnknown(
          data['expected_seq']!,
          _expectedSeqMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expectedSeqMeta);
    }
    if (data.containsKey('epoch')) {
      context.handle(
        _epochMeta,
        epoch.isAcceptableOrUnknown(data['epoch']!, _epochMeta),
      );
    } else if (isInserting) {
      context.missing(_epochMeta);
    }
    if (data.containsKey('replace')) {
      context.handle(
        _replaceMeta,
        replace.isAcceptableOrUnknown(data['replace']!, _replaceMeta),
      );
    } else if (isInserting) {
      context.missing(_replaceMeta);
    }
    if (data.containsKey('covered_json')) {
      context.handle(
        _coveredJsonMeta,
        coveredJson.isAcceptableOrUnknown(
          data['covered_json']!,
          _coveredJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_coveredJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncFrozenRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncFrozenRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      requestId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}request_id'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      expectedSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_seq'],
      )!,
      epoch: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}epoch'],
      )!,
      replace: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}replace'],
      )!,
      coveredJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}covered_json'],
      )!,
    );
  }

  @override
  $SyncFrozenRowsTable createAlias(String alias) {
    return $SyncFrozenRowsTable(attachedDatabase, alias);
  }
}

class SyncFrozenRow extends DataClass implements Insertable<SyncFrozenRow> {
  final int id;
  final String requestId;
  final String body;
  final int expectedSeq;
  final int epoch;
  final bool replace;
  final String coveredJson;
  const SyncFrozenRow({
    required this.id,
    required this.requestId,
    required this.body,
    required this.expectedSeq,
    required this.epoch,
    required this.replace,
    required this.coveredJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['request_id'] = Variable<String>(requestId);
    map['body'] = Variable<String>(body);
    map['expected_seq'] = Variable<int>(expectedSeq);
    map['epoch'] = Variable<int>(epoch);
    map['replace'] = Variable<bool>(replace);
    map['covered_json'] = Variable<String>(coveredJson);
    return map;
  }

  SyncFrozenRowsCompanion toCompanion(bool nullToAbsent) {
    return SyncFrozenRowsCompanion(
      id: Value(id),
      requestId: Value(requestId),
      body: Value(body),
      expectedSeq: Value(expectedSeq),
      epoch: Value(epoch),
      replace: Value(replace),
      coveredJson: Value(coveredJson),
    );
  }

  factory SyncFrozenRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncFrozenRow(
      id: serializer.fromJson<int>(json['id']),
      requestId: serializer.fromJson<String>(json['requestId']),
      body: serializer.fromJson<String>(json['body']),
      expectedSeq: serializer.fromJson<int>(json['expectedSeq']),
      epoch: serializer.fromJson<int>(json['epoch']),
      replace: serializer.fromJson<bool>(json['replace']),
      coveredJson: serializer.fromJson<String>(json['coveredJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'requestId': serializer.toJson<String>(requestId),
      'body': serializer.toJson<String>(body),
      'expectedSeq': serializer.toJson<int>(expectedSeq),
      'epoch': serializer.toJson<int>(epoch),
      'replace': serializer.toJson<bool>(replace),
      'coveredJson': serializer.toJson<String>(coveredJson),
    };
  }

  SyncFrozenRow copyWith({
    int? id,
    String? requestId,
    String? body,
    int? expectedSeq,
    int? epoch,
    bool? replace,
    String? coveredJson,
  }) => SyncFrozenRow(
    id: id ?? this.id,
    requestId: requestId ?? this.requestId,
    body: body ?? this.body,
    expectedSeq: expectedSeq ?? this.expectedSeq,
    epoch: epoch ?? this.epoch,
    replace: replace ?? this.replace,
    coveredJson: coveredJson ?? this.coveredJson,
  );
  SyncFrozenRow copyWithCompanion(SyncFrozenRowsCompanion data) {
    return SyncFrozenRow(
      id: data.id.present ? data.id.value : this.id,
      requestId: data.requestId.present ? data.requestId.value : this.requestId,
      body: data.body.present ? data.body.value : this.body,
      expectedSeq: data.expectedSeq.present
          ? data.expectedSeq.value
          : this.expectedSeq,
      epoch: data.epoch.present ? data.epoch.value : this.epoch,
      replace: data.replace.present ? data.replace.value : this.replace,
      coveredJson: data.coveredJson.present
          ? data.coveredJson.value
          : this.coveredJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncFrozenRow(')
          ..write('id: $id, ')
          ..write('requestId: $requestId, ')
          ..write('body: $body, ')
          ..write('expectedSeq: $expectedSeq, ')
          ..write('epoch: $epoch, ')
          ..write('replace: $replace, ')
          ..write('coveredJson: $coveredJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    requestId,
    body,
    expectedSeq,
    epoch,
    replace,
    coveredJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncFrozenRow &&
          other.id == this.id &&
          other.requestId == this.requestId &&
          other.body == this.body &&
          other.expectedSeq == this.expectedSeq &&
          other.epoch == this.epoch &&
          other.replace == this.replace &&
          other.coveredJson == this.coveredJson);
}

class SyncFrozenRowsCompanion extends UpdateCompanion<SyncFrozenRow> {
  final Value<int> id;
  final Value<String> requestId;
  final Value<String> body;
  final Value<int> expectedSeq;
  final Value<int> epoch;
  final Value<bool> replace;
  final Value<String> coveredJson;
  const SyncFrozenRowsCompanion({
    this.id = const Value.absent(),
    this.requestId = const Value.absent(),
    this.body = const Value.absent(),
    this.expectedSeq = const Value.absent(),
    this.epoch = const Value.absent(),
    this.replace = const Value.absent(),
    this.coveredJson = const Value.absent(),
  });
  SyncFrozenRowsCompanion.insert({
    this.id = const Value.absent(),
    required String requestId,
    required String body,
    required int expectedSeq,
    required int epoch,
    required bool replace,
    required String coveredJson,
  }) : requestId = Value(requestId),
       body = Value(body),
       expectedSeq = Value(expectedSeq),
       epoch = Value(epoch),
       replace = Value(replace),
       coveredJson = Value(coveredJson);
  static Insertable<SyncFrozenRow> custom({
    Expression<int>? id,
    Expression<String>? requestId,
    Expression<String>? body,
    Expression<int>? expectedSeq,
    Expression<int>? epoch,
    Expression<bool>? replace,
    Expression<String>? coveredJson,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (requestId != null) 'request_id': requestId,
      if (body != null) 'body': body,
      if (expectedSeq != null) 'expected_seq': expectedSeq,
      if (epoch != null) 'epoch': epoch,
      if (replace != null) 'replace': replace,
      if (coveredJson != null) 'covered_json': coveredJson,
    });
  }

  SyncFrozenRowsCompanion copyWith({
    Value<int>? id,
    Value<String>? requestId,
    Value<String>? body,
    Value<int>? expectedSeq,
    Value<int>? epoch,
    Value<bool>? replace,
    Value<String>? coveredJson,
  }) {
    return SyncFrozenRowsCompanion(
      id: id ?? this.id,
      requestId: requestId ?? this.requestId,
      body: body ?? this.body,
      expectedSeq: expectedSeq ?? this.expectedSeq,
      epoch: epoch ?? this.epoch,
      replace: replace ?? this.replace,
      coveredJson: coveredJson ?? this.coveredJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (requestId.present) {
      map['request_id'] = Variable<String>(requestId.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (expectedSeq.present) {
      map['expected_seq'] = Variable<int>(expectedSeq.value);
    }
    if (epoch.present) {
      map['epoch'] = Variable<int>(epoch.value);
    }
    if (replace.present) {
      map['replace'] = Variable<bool>(replace.value);
    }
    if (coveredJson.present) {
      map['covered_json'] = Variable<String>(coveredJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncFrozenRowsCompanion(')
          ..write('id: $id, ')
          ..write('requestId: $requestId, ')
          ..write('body: $body, ')
          ..write('expectedSeq: $expectedSeq, ')
          ..write('epoch: $epoch, ')
          ..write('replace: $replace, ')
          ..write('coveredJson: $coveredJson')
          ..write(')'))
        .toString();
  }
}

class $SyncConflictRowsTable extends SyncConflictRows
    with TableInfo<$SyncConflictRowsTable, SyncConflictRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncConflictRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemTypeMeta = const VerificationMeta(
    'itemType',
  );
  @override
  late final GeneratedColumn<String> itemType = GeneratedColumn<String>(
    'item_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remotePortableJsonMeta =
      const VerificationMeta('remotePortableJson');
  @override
  late final GeneratedColumn<String> remotePortableJson =
      GeneratedColumn<String>(
        'remote_portable_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _remoteRevisionMeta = const VerificationMeta(
    'remoteRevision',
  );
  @override
  late final GeneratedColumn<int> remoteRevision = GeneratedColumn<int>(
    'remote_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _remoteEpochMeta = const VerificationMeta(
    'remoteEpoch',
  );
  @override
  late final GeneratedColumn<int> remoteEpoch = GeneratedColumn<int>(
    'remote_epoch',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _localPortableJsonMeta = const VerificationMeta(
    'localPortableJson',
  );
  @override
  late final GeneratedColumn<String> localPortableJson =
      GeneratedColumn<String>(
        'local_portable_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _detectedAtMeta = const VerificationMeta(
    'detectedAt',
  );
  @override
  late final GeneratedColumn<DateTime> detectedAt = GeneratedColumn<DateTime>(
    'detected_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    itemType,
    itemId,
    kind,
    remotePortableJson,
    remoteRevision,
    remoteEpoch,
    localPortableJson,
    detectedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_conflict_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncConflictRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_type')) {
      context.handle(
        _itemTypeMeta,
        itemType.isAcceptableOrUnknown(data['item_type']!, _itemTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_itemTypeMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('remote_portable_json')) {
      context.handle(
        _remotePortableJsonMeta,
        remotePortableJson.isAcceptableOrUnknown(
          data['remote_portable_json']!,
          _remotePortableJsonMeta,
        ),
      );
    }
    if (data.containsKey('remote_revision')) {
      context.handle(
        _remoteRevisionMeta,
        remoteRevision.isAcceptableOrUnknown(
          data['remote_revision']!,
          _remoteRevisionMeta,
        ),
      );
    }
    if (data.containsKey('remote_epoch')) {
      context.handle(
        _remoteEpochMeta,
        remoteEpoch.isAcceptableOrUnknown(
          data['remote_epoch']!,
          _remoteEpochMeta,
        ),
      );
    }
    if (data.containsKey('local_portable_json')) {
      context.handle(
        _localPortableJsonMeta,
        localPortableJson.isAcceptableOrUnknown(
          data['local_portable_json']!,
          _localPortableJsonMeta,
        ),
      );
    }
    if (data.containsKey('detected_at')) {
      context.handle(
        _detectedAtMeta,
        detectedAt.isAcceptableOrUnknown(data['detected_at']!, _detectedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_detectedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemType, itemId};
  @override
  SyncConflictRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncConflictRow(
      itemType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_type'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      remotePortableJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_portable_json'],
      ),
      remoteRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remote_revision'],
      )!,
      remoteEpoch: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remote_epoch'],
      )!,
      localPortableJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_portable_json'],
      ),
      detectedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}detected_at'],
      )!,
    );
  }

  @override
  $SyncConflictRowsTable createAlias(String alias) {
    return $SyncConflictRowsTable(attachedDatabase, alias);
  }
}

class SyncConflictRow extends DataClass implements Insertable<SyncConflictRow> {
  final String itemType;
  final String itemId;
  final String kind;
  final String? remotePortableJson;
  final int remoteRevision;
  final int remoteEpoch;
  final String? localPortableJson;
  final DateTime detectedAt;
  const SyncConflictRow({
    required this.itemType,
    required this.itemId,
    required this.kind,
    this.remotePortableJson,
    required this.remoteRevision,
    required this.remoteEpoch,
    this.localPortableJson,
    required this.detectedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_type'] = Variable<String>(itemType);
    map['item_id'] = Variable<String>(itemId);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || remotePortableJson != null) {
      map['remote_portable_json'] = Variable<String>(remotePortableJson);
    }
    map['remote_revision'] = Variable<int>(remoteRevision);
    map['remote_epoch'] = Variable<int>(remoteEpoch);
    if (!nullToAbsent || localPortableJson != null) {
      map['local_portable_json'] = Variable<String>(localPortableJson);
    }
    map['detected_at'] = Variable<DateTime>(detectedAt);
    return map;
  }

  SyncConflictRowsCompanion toCompanion(bool nullToAbsent) {
    return SyncConflictRowsCompanion(
      itemType: Value(itemType),
      itemId: Value(itemId),
      kind: Value(kind),
      remotePortableJson: remotePortableJson == null && nullToAbsent
          ? const Value.absent()
          : Value(remotePortableJson),
      remoteRevision: Value(remoteRevision),
      remoteEpoch: Value(remoteEpoch),
      localPortableJson: localPortableJson == null && nullToAbsent
          ? const Value.absent()
          : Value(localPortableJson),
      detectedAt: Value(detectedAt),
    );
  }

  factory SyncConflictRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncConflictRow(
      itemType: serializer.fromJson<String>(json['itemType']),
      itemId: serializer.fromJson<String>(json['itemId']),
      kind: serializer.fromJson<String>(json['kind']),
      remotePortableJson: serializer.fromJson<String?>(
        json['remotePortableJson'],
      ),
      remoteRevision: serializer.fromJson<int>(json['remoteRevision']),
      remoteEpoch: serializer.fromJson<int>(json['remoteEpoch']),
      localPortableJson: serializer.fromJson<String?>(
        json['localPortableJson'],
      ),
      detectedAt: serializer.fromJson<DateTime>(json['detectedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'itemType': serializer.toJson<String>(itemType),
      'itemId': serializer.toJson<String>(itemId),
      'kind': serializer.toJson<String>(kind),
      'remotePortableJson': serializer.toJson<String?>(remotePortableJson),
      'remoteRevision': serializer.toJson<int>(remoteRevision),
      'remoteEpoch': serializer.toJson<int>(remoteEpoch),
      'localPortableJson': serializer.toJson<String?>(localPortableJson),
      'detectedAt': serializer.toJson<DateTime>(detectedAt),
    };
  }

  SyncConflictRow copyWith({
    String? itemType,
    String? itemId,
    String? kind,
    Value<String?> remotePortableJson = const Value.absent(),
    int? remoteRevision,
    int? remoteEpoch,
    Value<String?> localPortableJson = const Value.absent(),
    DateTime? detectedAt,
  }) => SyncConflictRow(
    itemType: itemType ?? this.itemType,
    itemId: itemId ?? this.itemId,
    kind: kind ?? this.kind,
    remotePortableJson: remotePortableJson.present
        ? remotePortableJson.value
        : this.remotePortableJson,
    remoteRevision: remoteRevision ?? this.remoteRevision,
    remoteEpoch: remoteEpoch ?? this.remoteEpoch,
    localPortableJson: localPortableJson.present
        ? localPortableJson.value
        : this.localPortableJson,
    detectedAt: detectedAt ?? this.detectedAt,
  );
  SyncConflictRow copyWithCompanion(SyncConflictRowsCompanion data) {
    return SyncConflictRow(
      itemType: data.itemType.present ? data.itemType.value : this.itemType,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      kind: data.kind.present ? data.kind.value : this.kind,
      remotePortableJson: data.remotePortableJson.present
          ? data.remotePortableJson.value
          : this.remotePortableJson,
      remoteRevision: data.remoteRevision.present
          ? data.remoteRevision.value
          : this.remoteRevision,
      remoteEpoch: data.remoteEpoch.present
          ? data.remoteEpoch.value
          : this.remoteEpoch,
      localPortableJson: data.localPortableJson.present
          ? data.localPortableJson.value
          : this.localPortableJson,
      detectedAt: data.detectedAt.present
          ? data.detectedAt.value
          : this.detectedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncConflictRow(')
          ..write('itemType: $itemType, ')
          ..write('itemId: $itemId, ')
          ..write('kind: $kind, ')
          ..write('remotePortableJson: $remotePortableJson, ')
          ..write('remoteRevision: $remoteRevision, ')
          ..write('remoteEpoch: $remoteEpoch, ')
          ..write('localPortableJson: $localPortableJson, ')
          ..write('detectedAt: $detectedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    itemType,
    itemId,
    kind,
    remotePortableJson,
    remoteRevision,
    remoteEpoch,
    localPortableJson,
    detectedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncConflictRow &&
          other.itemType == this.itemType &&
          other.itemId == this.itemId &&
          other.kind == this.kind &&
          other.remotePortableJson == this.remotePortableJson &&
          other.remoteRevision == this.remoteRevision &&
          other.remoteEpoch == this.remoteEpoch &&
          other.localPortableJson == this.localPortableJson &&
          other.detectedAt == this.detectedAt);
}

class SyncConflictRowsCompanion extends UpdateCompanion<SyncConflictRow> {
  final Value<String> itemType;
  final Value<String> itemId;
  final Value<String> kind;
  final Value<String?> remotePortableJson;
  final Value<int> remoteRevision;
  final Value<int> remoteEpoch;
  final Value<String?> localPortableJson;
  final Value<DateTime> detectedAt;
  final Value<int> rowid;
  const SyncConflictRowsCompanion({
    this.itemType = const Value.absent(),
    this.itemId = const Value.absent(),
    this.kind = const Value.absent(),
    this.remotePortableJson = const Value.absent(),
    this.remoteRevision = const Value.absent(),
    this.remoteEpoch = const Value.absent(),
    this.localPortableJson = const Value.absent(),
    this.detectedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncConflictRowsCompanion.insert({
    required String itemType,
    required String itemId,
    required String kind,
    this.remotePortableJson = const Value.absent(),
    this.remoteRevision = const Value.absent(),
    this.remoteEpoch = const Value.absent(),
    this.localPortableJson = const Value.absent(),
    required DateTime detectedAt,
    this.rowid = const Value.absent(),
  }) : itemType = Value(itemType),
       itemId = Value(itemId),
       kind = Value(kind),
       detectedAt = Value(detectedAt);
  static Insertable<SyncConflictRow> custom({
    Expression<String>? itemType,
    Expression<String>? itemId,
    Expression<String>? kind,
    Expression<String>? remotePortableJson,
    Expression<int>? remoteRevision,
    Expression<int>? remoteEpoch,
    Expression<String>? localPortableJson,
    Expression<DateTime>? detectedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemType != null) 'item_type': itemType,
      if (itemId != null) 'item_id': itemId,
      if (kind != null) 'kind': kind,
      if (remotePortableJson != null)
        'remote_portable_json': remotePortableJson,
      if (remoteRevision != null) 'remote_revision': remoteRevision,
      if (remoteEpoch != null) 'remote_epoch': remoteEpoch,
      if (localPortableJson != null) 'local_portable_json': localPortableJson,
      if (detectedAt != null) 'detected_at': detectedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncConflictRowsCompanion copyWith({
    Value<String>? itemType,
    Value<String>? itemId,
    Value<String>? kind,
    Value<String?>? remotePortableJson,
    Value<int>? remoteRevision,
    Value<int>? remoteEpoch,
    Value<String?>? localPortableJson,
    Value<DateTime>? detectedAt,
    Value<int>? rowid,
  }) {
    return SyncConflictRowsCompanion(
      itemType: itemType ?? this.itemType,
      itemId: itemId ?? this.itemId,
      kind: kind ?? this.kind,
      remotePortableJson: remotePortableJson ?? this.remotePortableJson,
      remoteRevision: remoteRevision ?? this.remoteRevision,
      remoteEpoch: remoteEpoch ?? this.remoteEpoch,
      localPortableJson: localPortableJson ?? this.localPortableJson,
      detectedAt: detectedAt ?? this.detectedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemType.present) {
      map['item_type'] = Variable<String>(itemType.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (remotePortableJson.present) {
      map['remote_portable_json'] = Variable<String>(remotePortableJson.value);
    }
    if (remoteRevision.present) {
      map['remote_revision'] = Variable<int>(remoteRevision.value);
    }
    if (remoteEpoch.present) {
      map['remote_epoch'] = Variable<int>(remoteEpoch.value);
    }
    if (localPortableJson.present) {
      map['local_portable_json'] = Variable<String>(localPortableJson.value);
    }
    if (detectedAt.present) {
      map['detected_at'] = Variable<DateTime>(detectedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncConflictRowsCompanion(')
          ..write('itemType: $itemType, ')
          ..write('itemId: $itemId, ')
          ..write('kind: $kind, ')
          ..write('remotePortableJson: $remotePortableJson, ')
          ..write('remoteRevision: $remoteRevision, ')
          ..write('remoteEpoch: $remoteEpoch, ')
          ..write('localPortableJson: $localPortableJson, ')
          ..write('detectedAt: $detectedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $GroupRowsTable groupRows = $GroupRowsTable(this);
  late final $VaultRowsTable vaultRows = $VaultRowsTable(this);
  late final $ProfileRowsTable profileRows = $ProfileRowsTable(this);
  late final $SnippetRowsTable snippetRows = $SnippetRowsTable(this);
  late final $SyncMetaRowsTable syncMetaRows = $SyncMetaRowsTable(this);
  late final $SyncShadowRowsTable syncShadowRows = $SyncShadowRowsTable(this);
  late final $SyncOutboxRowsTable syncOutboxRows = $SyncOutboxRowsTable(this);
  late final $SyncFrozenRowsTable syncFrozenRows = $SyncFrozenRowsTable(this);
  late final $SyncConflictRowsTable syncConflictRows = $SyncConflictRowsTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    groupRows,
    vaultRows,
    profileRows,
    snippetRows,
    syncMetaRows,
    syncShadowRows,
    syncOutboxRows,
    syncFrozenRows,
    syncConflictRows,
  ];
}

typedef $$GroupRowsTableCreateCompanionBuilder = GroupRowsCompanion Function({
  required String id,
  required String name,
  Value<String?> parentId,
  Value<String> icon,
  Value<int> sortOrder,
  required String createdAt,
  Value<int> rowid,
});
typedef $$GroupRowsTableUpdateCompanionBuilder = GroupRowsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String?> parentId,
  Value<String> icon,
  Value<int> sortOrder,
  Value<String> createdAt,
  Value<int> rowid,
});

class $$GroupRowsTableFilterComposer
    extends Composer<_$AppDatabase, $GroupRowsTable> {
  $$GroupRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$GroupRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $GroupRowsTable> {
  $$GroupRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GroupRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GroupRowsTable> {
  $$GroupRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$GroupRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GroupRowsTable,
          GroupRow,
          $$GroupRowsTableFilterComposer,
          $$GroupRowsTableOrderingComposer,
          $$GroupRowsTableAnnotationComposer,
          $$GroupRowsTableCreateCompanionBuilder,
          $$GroupRowsTableUpdateCompanionBuilder,
          (GroupRow, BaseReferences<_$AppDatabase, $GroupRowsTable, GroupRow>),
          GroupRow,
          PrefetchHooks Function()
        > {
  $$GroupRowsTableTableManager(_$AppDatabase db, $GroupRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroupRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroupRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GroupRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroupRowsCompanion(
                id: id,
                name: name,
                parentId: parentId,
                icon: icon,
                sortOrder: sortOrder,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> parentId = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                required String createdAt,
                Value<int> rowid = const Value.absent(),
              }) => GroupRowsCompanion.insert(
                id: id,
                name: name,
                parentId: parentId,
                icon: icon,
                sortOrder: sortOrder,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GroupRowsTable, GroupRow>(table),
                  BaseReferences<_$AppDatabase, $GroupRowsTable, GroupRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$GroupRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GroupRowsTable,
      GroupRow,
      $$GroupRowsTableFilterComposer,
      $$GroupRowsTableOrderingComposer,
      $$GroupRowsTableAnnotationComposer,
      $$GroupRowsTableCreateCompanionBuilder,
      $$GroupRowsTableUpdateCompanionBuilder,
      (GroupRow, BaseReferences<_$AppDatabase, $GroupRowsTable, GroupRow>),
      GroupRow,
      PrefetchHooks Function()
    >;
typedef $$VaultRowsTableCreateCompanionBuilder = VaultRowsCompanion Function({
  required String id,
  required String name,
  required String type,
  Value<String> username,
  Value<String> remark,
  Value<String> fingerprint,
  Value<String> credentialJson,
  required String createdAt,
  required String updatedAt,
  Value<int> rowid,
});
typedef $$VaultRowsTableUpdateCompanionBuilder = VaultRowsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> type,
  Value<String> username,
  Value<String> remark,
  Value<String> fingerprint,
  Value<String> credentialJson,
  Value<String> createdAt,
  Value<String> updatedAt,
  Value<int> rowid,
});

class $$VaultRowsTableFilterComposer
    extends Composer<_$AppDatabase, $VaultRowsTable> {
  $$VaultRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remark => $composableBuilder(
    column: $table.remark,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get credentialJson => $composableBuilder(
    column: $table.credentialJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VaultRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $VaultRowsTable> {
  $$VaultRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remark => $composableBuilder(
    column: $table.remark,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get credentialJson => $composableBuilder(
    column: $table.credentialJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VaultRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $VaultRowsTable> {
  $$VaultRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get remark =>
      $composableBuilder(column: $table.remark, builder: (column) => column);

  GeneratedColumn<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => column,
  );

  GeneratedColumn<String> get credentialJson => $composableBuilder(
    column: $table.credentialJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$VaultRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VaultRowsTable,
          VaultRow,
          $$VaultRowsTableFilterComposer,
          $$VaultRowsTableOrderingComposer,
          $$VaultRowsTableAnnotationComposer,
          $$VaultRowsTableCreateCompanionBuilder,
          $$VaultRowsTableUpdateCompanionBuilder,
          (VaultRow, BaseReferences<_$AppDatabase, $VaultRowsTable, VaultRow>),
          VaultRow,
          PrefetchHooks Function()
        > {
  $$VaultRowsTableTableManager(_$AppDatabase db, $VaultRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VaultRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VaultRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VaultRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<String> remark = const Value.absent(),
                Value<String> fingerprint = const Value.absent(),
                Value<String> credentialJson = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VaultRowsCompanion(
                id: id,
                name: name,
                type: type,
                username: username,
                remark: remark,
                fingerprint: fingerprint,
                credentialJson: credentialJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String type,
                Value<String> username = const Value.absent(),
                Value<String> remark = const Value.absent(),
                Value<String> fingerprint = const Value.absent(),
                Value<String> credentialJson = const Value.absent(),
                required String createdAt,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => VaultRowsCompanion.insert(
                id: id,
                name: name,
                type: type,
                username: username,
                remark: remark,
                fingerprint: fingerprint,
                credentialJson: credentialJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VaultRowsTable, VaultRow>(table),
                  BaseReferences<_$AppDatabase, $VaultRowsTable, VaultRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VaultRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VaultRowsTable,
      VaultRow,
      $$VaultRowsTableFilterComposer,
      $$VaultRowsTableOrderingComposer,
      $$VaultRowsTableAnnotationComposer,
      $$VaultRowsTableCreateCompanionBuilder,
      $$VaultRowsTableUpdateCompanionBuilder,
      (VaultRow, BaseReferences<_$AppDatabase, $VaultRowsTable, VaultRow>),
      VaultRow,
      PrefetchHooks Function()
    >;
typedef $$ProfileRowsTableCreateCompanionBuilder =
    ProfileRowsCompanion Function({
      required String id,
      required String name,
      required String host,
      required int port,
      required String username,
      required String authType,
      Value<String?> icon,
      Value<String?> vaultId,
      Value<String?> inlineCredentialJson,
      Value<String?> proxyPassword,
      Value<String?> groupId,
      Value<String> tagsJson,
      Value<String> options,
      Value<String> note,
      Value<int> sortOrder,
      required String createdAt,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$ProfileRowsTableUpdateCompanionBuilder =
    ProfileRowsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> host,
      Value<int> port,
      Value<String> username,
      Value<String> authType,
      Value<String?> icon,
      Value<String?> vaultId,
      Value<String?> inlineCredentialJson,
      Value<String?> proxyPassword,
      Value<String?> groupId,
      Value<String> tagsJson,
      Value<String> options,
      Value<String> note,
      Value<int> sortOrder,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> rowid,
    });

class $$ProfileRowsTableFilterComposer
    extends Composer<_$AppDatabase, $ProfileRowsTable> {
  $$ProfileRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get host => $composableBuilder(
    column: $table.host,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authType => $composableBuilder(
    column: $table.authType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vaultId => $composableBuilder(
    column: $table.vaultId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inlineCredentialJson => $composableBuilder(
    column: $table.inlineCredentialJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get proxyPassword => $composableBuilder(
    column: $table.proxyPassword,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get options => $composableBuilder(
    column: $table.options,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProfileRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProfileRowsTable> {
  $$ProfileRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get host => $composableBuilder(
    column: $table.host,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authType => $composableBuilder(
    column: $table.authType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vaultId => $composableBuilder(
    column: $table.vaultId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inlineCredentialJson => $composableBuilder(
    column: $table.inlineCredentialJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get proxyPassword => $composableBuilder(
    column: $table.proxyPassword,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get options => $composableBuilder(
    column: $table.options,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProfileRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProfileRowsTable> {
  $$ProfileRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get host =>
      $composableBuilder(column: $table.host, builder: (column) => column);

  GeneratedColumn<int> get port =>
      $composableBuilder(column: $table.port, builder: (column) => column);

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get authType =>
      $composableBuilder(column: $table.authType, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get vaultId =>
      $composableBuilder(column: $table.vaultId, builder: (column) => column);

  GeneratedColumn<String> get inlineCredentialJson => $composableBuilder(
    column: $table.inlineCredentialJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get proxyPassword => $composableBuilder(
    column: $table.proxyPassword,
    builder: (column) => column,
  );

  GeneratedColumn<String> get groupId =>
      $composableBuilder(column: $table.groupId, builder: (column) => column);

  GeneratedColumn<String> get tagsJson =>
      $composableBuilder(column: $table.tagsJson, builder: (column) => column);

  GeneratedColumn<String> get options =>
      $composableBuilder(column: $table.options, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ProfileRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProfileRowsTable,
          ProfileRow,
          $$ProfileRowsTableFilterComposer,
          $$ProfileRowsTableOrderingComposer,
          $$ProfileRowsTableAnnotationComposer,
          $$ProfileRowsTableCreateCompanionBuilder,
          $$ProfileRowsTableUpdateCompanionBuilder,
          (
            ProfileRow,
            BaseReferences<_$AppDatabase, $ProfileRowsTable, ProfileRow>,
          ),
          ProfileRow,
          PrefetchHooks Function()
        > {
  $$ProfileRowsTableTableManager(_$AppDatabase db, $ProfileRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfileRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfileRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfileRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> host = const Value.absent(),
                Value<int> port = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<String> authType = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<String?> vaultId = const Value.absent(),
                Value<String?> inlineCredentialJson = const Value.absent(),
                Value<String?> proxyPassword = const Value.absent(),
                Value<String?> groupId = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<String> options = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfileRowsCompanion(
                id: id,
                name: name,
                host: host,
                port: port,
                username: username,
                authType: authType,
                icon: icon,
                vaultId: vaultId,
                inlineCredentialJson: inlineCredentialJson,
                proxyPassword: proxyPassword,
                groupId: groupId,
                tagsJson: tagsJson,
                options: options,
                note: note,
                sortOrder: sortOrder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String host,
                required int port,
                required String username,
                required String authType,
                Value<String?> icon = const Value.absent(),
                Value<String?> vaultId = const Value.absent(),
                Value<String?> inlineCredentialJson = const Value.absent(),
                Value<String?> proxyPassword = const Value.absent(),
                Value<String?> groupId = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<String> options = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                required String createdAt,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ProfileRowsCompanion.insert(
                id: id,
                name: name,
                host: host,
                port: port,
                username: username,
                authType: authType,
                icon: icon,
                vaultId: vaultId,
                inlineCredentialJson: inlineCredentialJson,
                proxyPassword: proxyPassword,
                groupId: groupId,
                tagsJson: tagsJson,
                options: options,
                note: note,
                sortOrder: sortOrder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProfileRowsTable, ProfileRow>(table),
                  BaseReferences<_$AppDatabase, $ProfileRowsTable, ProfileRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProfileRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProfileRowsTable,
      ProfileRow,
      $$ProfileRowsTableFilterComposer,
      $$ProfileRowsTableOrderingComposer,
      $$ProfileRowsTableAnnotationComposer,
      $$ProfileRowsTableCreateCompanionBuilder,
      $$ProfileRowsTableUpdateCompanionBuilder,
      (
        ProfileRow,
        BaseReferences<_$AppDatabase, $ProfileRowsTable, ProfileRow>,
      ),
      ProfileRow,
      PrefetchHooks Function()
    >;
typedef $$SnippetRowsTableCreateCompanionBuilder =
    SnippetRowsCompanion Function({
      required String id,
      required String name,
      required String content,
      Value<String> description,
      Value<String> tagsJson,
      Value<bool> isGlobal,
      required String createdAt,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$SnippetRowsTableUpdateCompanionBuilder =
    SnippetRowsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> content,
      Value<String> description,
      Value<String> tagsJson,
      Value<bool> isGlobal,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> rowid,
    });

class $$SnippetRowsTableFilterComposer
    extends Composer<_$AppDatabase, $SnippetRowsTable> {
  $$SnippetRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isGlobal => $composableBuilder(
    column: $table.isGlobal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SnippetRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $SnippetRowsTable> {
  $$SnippetRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isGlobal => $composableBuilder(
    column: $table.isGlobal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SnippetRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SnippetRowsTable> {
  $$SnippetRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tagsJson =>
      $composableBuilder(column: $table.tagsJson, builder: (column) => column);

  GeneratedColumn<bool> get isGlobal =>
      $composableBuilder(column: $table.isGlobal, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SnippetRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SnippetRowsTable,
          SnippetRow,
          $$SnippetRowsTableFilterComposer,
          $$SnippetRowsTableOrderingComposer,
          $$SnippetRowsTableAnnotationComposer,
          $$SnippetRowsTableCreateCompanionBuilder,
          $$SnippetRowsTableUpdateCompanionBuilder,
          (
            SnippetRow,
            BaseReferences<_$AppDatabase, $SnippetRowsTable, SnippetRow>,
          ),
          SnippetRow,
          PrefetchHooks Function()
        > {
  $$SnippetRowsTableTableManager(_$AppDatabase db, $SnippetRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SnippetRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SnippetRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SnippetRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<bool> isGlobal = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SnippetRowsCompanion(
                id: id,
                name: name,
                content: content,
                description: description,
                tagsJson: tagsJson,
                isGlobal: isGlobal,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String content,
                Value<String> description = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<bool> isGlobal = const Value.absent(),
                required String createdAt,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SnippetRowsCompanion.insert(
                id: id,
                name: name,
                content: content,
                description: description,
                tagsJson: tagsJson,
                isGlobal: isGlobal,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SnippetRowsTable, SnippetRow>(table),
                  BaseReferences<_$AppDatabase, $SnippetRowsTable, SnippetRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SnippetRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SnippetRowsTable,
      SnippetRow,
      $$SnippetRowsTableFilterComposer,
      $$SnippetRowsTableOrderingComposer,
      $$SnippetRowsTableAnnotationComposer,
      $$SnippetRowsTableCreateCompanionBuilder,
      $$SnippetRowsTableUpdateCompanionBuilder,
      (
        SnippetRow,
        BaseReferences<_$AppDatabase, $SnippetRowsTable, SnippetRow>,
      ),
      SnippetRow,
      PrefetchHooks Function()
    >;
typedef $$SyncMetaRowsTableCreateCompanionBuilder =
    SyncMetaRowsCompanion Function({
      Value<int> id,
      required String deviceId,
      Value<String?> userId,
      Value<int> cursor,
      Value<int> epoch,
      Value<bool> initialized,
      Value<int> generation,
    });
typedef $$SyncMetaRowsTableUpdateCompanionBuilder =
    SyncMetaRowsCompanion Function({
      Value<int> id,
      Value<String> deviceId,
      Value<String?> userId,
      Value<int> cursor,
      Value<int> epoch,
      Value<bool> initialized,
      Value<int> generation,
    });

class $$SyncMetaRowsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncMetaRowsTable> {
  $$SyncMetaRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get initialized => $composableBuilder(
    column: $table.initialized,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncMetaRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncMetaRowsTable> {
  $$SyncMetaRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get initialized => $composableBuilder(
    column: $table.initialized,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncMetaRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncMetaRowsTable> {
  $$SyncMetaRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<int> get cursor =>
      $composableBuilder(column: $table.cursor, builder: (column) => column);

  GeneratedColumn<int> get epoch =>
      $composableBuilder(column: $table.epoch, builder: (column) => column);

  GeneratedColumn<bool> get initialized => $composableBuilder(
    column: $table.initialized,
    builder: (column) => column,
  );

  GeneratedColumn<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => column,
  );
}

class $$SyncMetaRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncMetaRowsTable,
          SyncMetaRow,
          $$SyncMetaRowsTableFilterComposer,
          $$SyncMetaRowsTableOrderingComposer,
          $$SyncMetaRowsTableAnnotationComposer,
          $$SyncMetaRowsTableCreateCompanionBuilder,
          $$SyncMetaRowsTableUpdateCompanionBuilder,
          (
            SyncMetaRow,
            BaseReferences<_$AppDatabase, $SyncMetaRowsTable, SyncMetaRow>,
          ),
          SyncMetaRow,
          PrefetchHooks Function()
        > {
  $$SyncMetaRowsTableTableManager(_$AppDatabase db, $SyncMetaRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncMetaRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncMetaRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncMetaRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<int> cursor = const Value.absent(),
                Value<int> epoch = const Value.absent(),
                Value<bool> initialized = const Value.absent(),
                Value<int> generation = const Value.absent(),
              }) => SyncMetaRowsCompanion(
                id: id,
                deviceId: deviceId,
                userId: userId,
                cursor: cursor,
                epoch: epoch,
                initialized: initialized,
                generation: generation,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String deviceId,
                Value<String?> userId = const Value.absent(),
                Value<int> cursor = const Value.absent(),
                Value<int> epoch = const Value.absent(),
                Value<bool> initialized = const Value.absent(),
                Value<int> generation = const Value.absent(),
              }) => SyncMetaRowsCompanion.insert(
                id: id,
                deviceId: deviceId,
                userId: userId,
                cursor: cursor,
                epoch: epoch,
                initialized: initialized,
                generation: generation,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncMetaRowsTable, SyncMetaRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncMetaRowsTable,
                    SyncMetaRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncMetaRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncMetaRowsTable,
      SyncMetaRow,
      $$SyncMetaRowsTableFilterComposer,
      $$SyncMetaRowsTableOrderingComposer,
      $$SyncMetaRowsTableAnnotationComposer,
      $$SyncMetaRowsTableCreateCompanionBuilder,
      $$SyncMetaRowsTableUpdateCompanionBuilder,
      (
        SyncMetaRow,
        BaseReferences<_$AppDatabase, $SyncMetaRowsTable, SyncMetaRow>,
      ),
      SyncMetaRow,
      PrefetchHooks Function()
    >;
typedef $$SyncShadowRowsTableCreateCompanionBuilder =
    SyncShadowRowsCompanion Function({
      required String itemType,
      required String itemId,
      required int revision,
      required int generation,
      required bool deleted,
      required int epoch,
      required String portableJson,
      Value<int> rowid,
    });
typedef $$SyncShadowRowsTableUpdateCompanionBuilder =
    SyncShadowRowsCompanion Function({
      Value<String> itemType,
      Value<String> itemId,
      Value<int> revision,
      Value<int> generation,
      Value<bool> deleted,
      Value<int> epoch,
      Value<String> portableJson,
      Value<int> rowid,
    });

class $$SyncShadowRowsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncShadowRowsTable> {
  $$SyncShadowRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get portableJson => $composableBuilder(
    column: $table.portableJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncShadowRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncShadowRowsTable> {
  $$SyncShadowRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get portableJson => $composableBuilder(
    column: $table.portableJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncShadowRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncShadowRowsTable> {
  $$SyncShadowRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemType =>
      $composableBuilder(column: $table.itemType, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get epoch =>
      $composableBuilder(column: $table.epoch, builder: (column) => column);

  GeneratedColumn<String> get portableJson => $composableBuilder(
    column: $table.portableJson,
    builder: (column) => column,
  );
}

class $$SyncShadowRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncShadowRowsTable,
          SyncShadowRow,
          $$SyncShadowRowsTableFilterComposer,
          $$SyncShadowRowsTableOrderingComposer,
          $$SyncShadowRowsTableAnnotationComposer,
          $$SyncShadowRowsTableCreateCompanionBuilder,
          $$SyncShadowRowsTableUpdateCompanionBuilder,
          (
            SyncShadowRow,
            BaseReferences<_$AppDatabase, $SyncShadowRowsTable, SyncShadowRow>,
          ),
          SyncShadowRow,
          PrefetchHooks Function()
        > {
  $$SyncShadowRowsTableTableManager(
    _$AppDatabase db,
    $SyncShadowRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncShadowRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncShadowRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncShadowRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> itemType = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> generation = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> epoch = const Value.absent(),
                Value<String> portableJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncShadowRowsCompanion(
                itemType: itemType,
                itemId: itemId,
                revision: revision,
                generation: generation,
                deleted: deleted,
                epoch: epoch,
                portableJson: portableJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String itemType,
                required String itemId,
                required int revision,
                required int generation,
                required bool deleted,
                required int epoch,
                required String portableJson,
                Value<int> rowid = const Value.absent(),
              }) => SyncShadowRowsCompanion.insert(
                itemType: itemType,
                itemId: itemId,
                revision: revision,
                generation: generation,
                deleted: deleted,
                epoch: epoch,
                portableJson: portableJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncShadowRowsTable, SyncShadowRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncShadowRowsTable,
                    SyncShadowRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncShadowRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncShadowRowsTable,
      SyncShadowRow,
      $$SyncShadowRowsTableFilterComposer,
      $$SyncShadowRowsTableOrderingComposer,
      $$SyncShadowRowsTableAnnotationComposer,
      $$SyncShadowRowsTableCreateCompanionBuilder,
      $$SyncShadowRowsTableUpdateCompanionBuilder,
      (
        SyncShadowRow,
        BaseReferences<_$AppDatabase, $SyncShadowRowsTable, SyncShadowRow>,
      ),
      SyncShadowRow,
      PrefetchHooks Function()
    >;
typedef $$SyncOutboxRowsTableCreateCompanionBuilder =
    SyncOutboxRowsCompanion Function({
      Value<int> sequence,
      required String itemType,
      required String itemId,
      required int revision,
      required int generation,
      required bool deleted,
      required String portableJson,
      required DateTime queuedAt,
    });
typedef $$SyncOutboxRowsTableUpdateCompanionBuilder =
    SyncOutboxRowsCompanion Function({
      Value<int> sequence,
      Value<String> itemType,
      Value<String> itemId,
      Value<int> revision,
      Value<int> generation,
      Value<bool> deleted,
      Value<String> portableJson,
      Value<DateTime> queuedAt,
    });

class $$SyncOutboxRowsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncOutboxRowsTable> {
  $$SyncOutboxRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get portableJson => $composableBuilder(
    column: $table.portableJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get queuedAt => $composableBuilder(
    column: $table.queuedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncOutboxRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncOutboxRowsTable> {
  $$SyncOutboxRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get portableJson => $composableBuilder(
    column: $table.portableJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get queuedAt => $composableBuilder(
    column: $table.queuedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncOutboxRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncOutboxRowsTable> {
  $$SyncOutboxRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<String> get itemType =>
      $composableBuilder(column: $table.itemType, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<int> get generation => $composableBuilder(
    column: $table.generation,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<String> get portableJson => $composableBuilder(
    column: $table.portableJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get queuedAt =>
      $composableBuilder(column: $table.queuedAt, builder: (column) => column);
}

class $$SyncOutboxRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncOutboxRowsTable,
          SyncOutboxRow,
          $$SyncOutboxRowsTableFilterComposer,
          $$SyncOutboxRowsTableOrderingComposer,
          $$SyncOutboxRowsTableAnnotationComposer,
          $$SyncOutboxRowsTableCreateCompanionBuilder,
          $$SyncOutboxRowsTableUpdateCompanionBuilder,
          (
            SyncOutboxRow,
            BaseReferences<_$AppDatabase, $SyncOutboxRowsTable, SyncOutboxRow>,
          ),
          SyncOutboxRow,
          PrefetchHooks Function()
        > {
  $$SyncOutboxRowsTableTableManager(
    _$AppDatabase db,
    $SyncOutboxRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncOutboxRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncOutboxRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncOutboxRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> sequence = const Value.absent(),
                Value<String> itemType = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> generation = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> portableJson = const Value.absent(),
                Value<DateTime> queuedAt = const Value.absent(),
              }) => SyncOutboxRowsCompanion(
                sequence: sequence,
                itemType: itemType,
                itemId: itemId,
                revision: revision,
                generation: generation,
                deleted: deleted,
                portableJson: portableJson,
                queuedAt: queuedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> sequence = const Value.absent(),
                required String itemType,
                required String itemId,
                required int revision,
                required int generation,
                required bool deleted,
                required String portableJson,
                required DateTime queuedAt,
              }) => SyncOutboxRowsCompanion.insert(
                sequence: sequence,
                itemType: itemType,
                itemId: itemId,
                revision: revision,
                generation: generation,
                deleted: deleted,
                portableJson: portableJson,
                queuedAt: queuedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncOutboxRowsTable, SyncOutboxRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncOutboxRowsTable,
                    SyncOutboxRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncOutboxRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncOutboxRowsTable,
      SyncOutboxRow,
      $$SyncOutboxRowsTableFilterComposer,
      $$SyncOutboxRowsTableOrderingComposer,
      $$SyncOutboxRowsTableAnnotationComposer,
      $$SyncOutboxRowsTableCreateCompanionBuilder,
      $$SyncOutboxRowsTableUpdateCompanionBuilder,
      (
        SyncOutboxRow,
        BaseReferences<_$AppDatabase, $SyncOutboxRowsTable, SyncOutboxRow>,
      ),
      SyncOutboxRow,
      PrefetchHooks Function()
    >;
typedef $$SyncFrozenRowsTableCreateCompanionBuilder =
    SyncFrozenRowsCompanion Function({
      Value<int> id,
      required String requestId,
      required String body,
      required int expectedSeq,
      required int epoch,
      required bool replace,
      required String coveredJson,
    });
typedef $$SyncFrozenRowsTableUpdateCompanionBuilder =
    SyncFrozenRowsCompanion Function({
      Value<int> id,
      Value<String> requestId,
      Value<String> body,
      Value<int> expectedSeq,
      Value<int> epoch,
      Value<bool> replace,
      Value<String> coveredJson,
    });

class $$SyncFrozenRowsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncFrozenRowsTable> {
  $$SyncFrozenRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requestId => $composableBuilder(
    column: $table.requestId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedSeq => $composableBuilder(
    column: $table.expectedSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get replace => $composableBuilder(
    column: $table.replace,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coveredJson => $composableBuilder(
    column: $table.coveredJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncFrozenRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncFrozenRowsTable> {
  $$SyncFrozenRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requestId => $composableBuilder(
    column: $table.requestId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedSeq => $composableBuilder(
    column: $table.expectedSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get replace => $composableBuilder(
    column: $table.replace,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coveredJson => $composableBuilder(
    column: $table.coveredJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncFrozenRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncFrozenRowsTable> {
  $$SyncFrozenRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get requestId =>
      $composableBuilder(column: $table.requestId, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<int> get expectedSeq => $composableBuilder(
    column: $table.expectedSeq,
    builder: (column) => column,
  );

  GeneratedColumn<int> get epoch =>
      $composableBuilder(column: $table.epoch, builder: (column) => column);

  GeneratedColumn<bool> get replace =>
      $composableBuilder(column: $table.replace, builder: (column) => column);

  GeneratedColumn<String> get coveredJson => $composableBuilder(
    column: $table.coveredJson,
    builder: (column) => column,
  );
}

class $$SyncFrozenRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncFrozenRowsTable,
          SyncFrozenRow,
          $$SyncFrozenRowsTableFilterComposer,
          $$SyncFrozenRowsTableOrderingComposer,
          $$SyncFrozenRowsTableAnnotationComposer,
          $$SyncFrozenRowsTableCreateCompanionBuilder,
          $$SyncFrozenRowsTableUpdateCompanionBuilder,
          (
            SyncFrozenRow,
            BaseReferences<_$AppDatabase, $SyncFrozenRowsTable, SyncFrozenRow>,
          ),
          SyncFrozenRow,
          PrefetchHooks Function()
        > {
  $$SyncFrozenRowsTableTableManager(
    _$AppDatabase db,
    $SyncFrozenRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncFrozenRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncFrozenRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncFrozenRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> requestId = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<int> expectedSeq = const Value.absent(),
                Value<int> epoch = const Value.absent(),
                Value<bool> replace = const Value.absent(),
                Value<String> coveredJson = const Value.absent(),
              }) => SyncFrozenRowsCompanion(
                id: id,
                requestId: requestId,
                body: body,
                expectedSeq: expectedSeq,
                epoch: epoch,
                replace: replace,
                coveredJson: coveredJson,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String requestId,
                required String body,
                required int expectedSeq,
                required int epoch,
                required bool replace,
                required String coveredJson,
              }) => SyncFrozenRowsCompanion.insert(
                id: id,
                requestId: requestId,
                body: body,
                expectedSeq: expectedSeq,
                epoch: epoch,
                replace: replace,
                coveredJson: coveredJson,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncFrozenRowsTable, SyncFrozenRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncFrozenRowsTable,
                    SyncFrozenRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncFrozenRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncFrozenRowsTable,
      SyncFrozenRow,
      $$SyncFrozenRowsTableFilterComposer,
      $$SyncFrozenRowsTableOrderingComposer,
      $$SyncFrozenRowsTableAnnotationComposer,
      $$SyncFrozenRowsTableCreateCompanionBuilder,
      $$SyncFrozenRowsTableUpdateCompanionBuilder,
      (
        SyncFrozenRow,
        BaseReferences<_$AppDatabase, $SyncFrozenRowsTable, SyncFrozenRow>,
      ),
      SyncFrozenRow,
      PrefetchHooks Function()
    >;
typedef $$SyncConflictRowsTableCreateCompanionBuilder =
    SyncConflictRowsCompanion Function({
      required String itemType,
      required String itemId,
      required String kind,
      Value<String?> remotePortableJson,
      Value<int> remoteRevision,
      Value<int> remoteEpoch,
      Value<String?> localPortableJson,
      required DateTime detectedAt,
      Value<int> rowid,
    });
typedef $$SyncConflictRowsTableUpdateCompanionBuilder =
    SyncConflictRowsCompanion Function({
      Value<String> itemType,
      Value<String> itemId,
      Value<String> kind,
      Value<String?> remotePortableJson,
      Value<int> remoteRevision,
      Value<int> remoteEpoch,
      Value<String?> localPortableJson,
      Value<DateTime> detectedAt,
      Value<int> rowid,
    });

class $$SyncConflictRowsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncConflictRowsTable> {
  $$SyncConflictRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remotePortableJson => $composableBuilder(
    column: $table.remotePortableJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remoteRevision => $composableBuilder(
    column: $table.remoteRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remoteEpoch => $composableBuilder(
    column: $table.remoteEpoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localPortableJson => $composableBuilder(
    column: $table.localPortableJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncConflictRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncConflictRowsTable> {
  $$SyncConflictRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remotePortableJson => $composableBuilder(
    column: $table.remotePortableJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remoteRevision => $composableBuilder(
    column: $table.remoteRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remoteEpoch => $composableBuilder(
    column: $table.remoteEpoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localPortableJson => $composableBuilder(
    column: $table.localPortableJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncConflictRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncConflictRowsTable> {
  $$SyncConflictRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemType =>
      $composableBuilder(column: $table.itemType, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get remotePortableJson => $composableBuilder(
    column: $table.remotePortableJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get remoteRevision => $composableBuilder(
    column: $table.remoteRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get remoteEpoch => $composableBuilder(
    column: $table.remoteEpoch,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localPortableJson => $composableBuilder(
    column: $table.localPortableJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => column,
  );
}

class $$SyncConflictRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncConflictRowsTable,
          SyncConflictRow,
          $$SyncConflictRowsTableFilterComposer,
          $$SyncConflictRowsTableOrderingComposer,
          $$SyncConflictRowsTableAnnotationComposer,
          $$SyncConflictRowsTableCreateCompanionBuilder,
          $$SyncConflictRowsTableUpdateCompanionBuilder,
          (
            SyncConflictRow,
            BaseReferences<
              _$AppDatabase,
              $SyncConflictRowsTable,
              SyncConflictRow
            >,
          ),
          SyncConflictRow,
          PrefetchHooks Function()
        > {
  $$SyncConflictRowsTableTableManager(
    _$AppDatabase db,
    $SyncConflictRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncConflictRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncConflictRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncConflictRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> itemType = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> remotePortableJson = const Value.absent(),
                Value<int> remoteRevision = const Value.absent(),
                Value<int> remoteEpoch = const Value.absent(),
                Value<String?> localPortableJson = const Value.absent(),
                Value<DateTime> detectedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncConflictRowsCompanion(
                itemType: itemType,
                itemId: itemId,
                kind: kind,
                remotePortableJson: remotePortableJson,
                remoteRevision: remoteRevision,
                remoteEpoch: remoteEpoch,
                localPortableJson: localPortableJson,
                detectedAt: detectedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String itemType,
                required String itemId,
                required String kind,
                Value<String?> remotePortableJson = const Value.absent(),
                Value<int> remoteRevision = const Value.absent(),
                Value<int> remoteEpoch = const Value.absent(),
                Value<String?> localPortableJson = const Value.absent(),
                required DateTime detectedAt,
                Value<int> rowid = const Value.absent(),
              }) => SyncConflictRowsCompanion.insert(
                itemType: itemType,
                itemId: itemId,
                kind: kind,
                remotePortableJson: remotePortableJson,
                remoteRevision: remoteRevision,
                remoteEpoch: remoteEpoch,
                localPortableJson: localPortableJson,
                detectedAt: detectedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncConflictRowsTable, SyncConflictRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncConflictRowsTable,
                    SyncConflictRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncConflictRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncConflictRowsTable,
      SyncConflictRow,
      $$SyncConflictRowsTableFilterComposer,
      $$SyncConflictRowsTableOrderingComposer,
      $$SyncConflictRowsTableAnnotationComposer,
      $$SyncConflictRowsTableCreateCompanionBuilder,
      $$SyncConflictRowsTableUpdateCompanionBuilder,
      (
        SyncConflictRow,
        BaseReferences<_$AppDatabase, $SyncConflictRowsTable, SyncConflictRow>,
      ),
      SyncConflictRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$GroupRowsTableTableManager get groupRows =>
      $$GroupRowsTableTableManager(_db, _db.groupRows);
  $$VaultRowsTableTableManager get vaultRows =>
      $$VaultRowsTableTableManager(_db, _db.vaultRows);
  $$ProfileRowsTableTableManager get profileRows =>
      $$ProfileRowsTableTableManager(_db, _db.profileRows);
  $$SnippetRowsTableTableManager get snippetRows =>
      $$SnippetRowsTableTableManager(_db, _db.snippetRows);
  $$SyncMetaRowsTableTableManager get syncMetaRows =>
      $$SyncMetaRowsTableTableManager(_db, _db.syncMetaRows);
  $$SyncShadowRowsTableTableManager get syncShadowRows =>
      $$SyncShadowRowsTableTableManager(_db, _db.syncShadowRows);
  $$SyncOutboxRowsTableTableManager get syncOutboxRows =>
      $$SyncOutboxRowsTableTableManager(_db, _db.syncOutboxRows);
  $$SyncFrozenRowsTableTableManager get syncFrozenRows =>
      $$SyncFrozenRowsTableTableManager(_db, _db.syncFrozenRows);
  $$SyncConflictRowsTableTableManager get syncConflictRows =>
      $$SyncConflictRowsTableTableManager(_db, _db.syncConflictRows);
}

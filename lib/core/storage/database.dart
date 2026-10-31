import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

part 'database.g.dart';

// --------------------------------------------------------------- 业务表

/// 分组。
class GroupRows extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get parentId => text().nullable()();
  TextColumn get icon => text().withDefault(const Constant(''))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get createdAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 凭据条目。credentialJson 为本地明文凭据材料（与桌面端 SQLite 策略一致）。
class VaultRows extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => text()(); // password | private_key
  TextColumn get username => text().withDefault(const Constant(''))();
  TextColumn get remark => text().withDefault(const Constant(''))();
  TextColumn get fingerprint => text().withDefault(const Constant(''))();
  TextColumn get credentialJson => text().withDefault(const Constant('{}'))();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 服务器连接条目。
class ProfileRows extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get host => text()();
  IntColumn get port => integer()();
  TextColumn get username => text()();
  TextColumn get authType => text()(); // none|password|key|agent|vault
  TextColumn get icon => text().nullable()();
  TextColumn get vaultId => text().nullable()();
  TextColumn get inlineCredentialJson => text().nullable()();
  TextColumn get proxyPassword => text().nullable()();
  TextColumn get groupId => text().nullable()();
  TextColumn get tagsJson => text().withDefault(const Constant('[]'))();
  TextColumn get options => text().withDefault(const Constant(''))();
  TextColumn get note => text().withDefault(const Constant(''))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 命令片段条目。
class SnippetRows extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get content => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get tagsJson => text().withDefault(const Constant('[]'))();
  BoolColumn get isGlobal => boolean().withDefault(const Constant(false))();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

// --------------------------------------------------------------- 同步表

/// 同步元状态（单行，id=0）。deviceId 与账号无关，注销不清除。
class SyncMetaRows extends Table {
  IntColumn get id => integer()();
  TextColumn get deviceId => text()();
  TextColumn get userId => text().nullable()(); // 数据归属的用户（换号隔离）
  IntColumn get cursor => integer().withDefault(const Constant(0))();
  IntColumn get epoch => integer().withDefault(const Constant(1))();
  BoolColumn get initialized => boolean().withDefault(const Constant(false))();
  IntColumn get generation => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 最近远端行（提供 baseRevision 与幂等判断）。
class SyncShadowRows extends Table {
  TextColumn get itemType => text()();
  TextColumn get itemId => text()();
  IntColumn get revision => integer()();
  IntColumn get generation => integer()();
  BoolColumn get deleted => boolean()();
  IntColumn get epoch => integer()();
  TextColumn get portableJson => text()(); // 墓碑为 'null'

  @override
  Set<Column> get primaryKey => {itemType, itemId};
}

/// 本地修订队列（outbox）。
class SyncOutboxRows extends Table {
  IntColumn get sequence => integer().autoIncrement()();
  TextColumn get itemType => text()();
  TextColumn get itemId => text()();
  IntColumn get revision => integer()();
  IntColumn get generation => integer()();
  BoolColumn get deleted => boolean()();
  TextColumn get portableJson => text()();
  DateTimeColumn get queuedAt => dateTime()();
}

/// 冻结的 push 请求（单行不变量，id=0）。
class SyncFrozenRows extends Table {
  IntColumn get id => integer()();
  TextColumn get requestId => text()();
  TextColumn get body => text()(); // 逐字节请求体，重发必须完全一致
  IntColumn get expectedSeq => integer()();
  IntColumn get epoch => integer()();
  BoolColumn get replace => boolean()();
  TextColumn get coveredJson => text()(); // [{itemType,itemId,revision}]

  @override
  Set<Column> get primaryKey => {id};
}

/// 冲突记录（条目冲突与依赖冲突）。
class SyncConflictRows extends Table {
  TextColumn get itemType => text()();
  TextColumn get itemId => text()();
  TextColumn get kind => text()(); // item | dependency
  TextColumn get remotePortableJson => text().nullable()();
  IntColumn get remoteRevision => integer().withDefault(const Constant(0))();
  IntColumn get remoteEpoch => integer().withDefault(const Constant(0))();
  TextColumn get localPortableJson => text().nullable()();
  DateTimeColumn get detectedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {itemType, itemId};
}

@DriftDatabase(
  tables: [
    GroupRows,
    VaultRows,
    ProfileRows,
    SnippetRows,
    SyncMetaRows,
    SyncShadowRows,
    SyncOutboxRows,
    SyncFrozenRows,
    SyncConflictRows,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.connection);

  @override
  int get schemaVersion => 1;

  /// 生成持久化 deviceId（首次调用创建）。
  Future<String> ensureDeviceId() async {
    final row = await select(syncMetaRows).getSingleOrNull();
    if (row != null && row.deviceId.isNotEmpty) return row.deviceId;
    final id = const Uuid().v4();
    if (row == null) {
      await into(syncMetaRows).insert(SyncMetaRowsCompanion.insert(
        id: const Value(0),
        deviceId: id,
      ));
    } else {
      await (update(syncMetaRows)..where((t) => t.id.equals(0)))
          .write(SyncMetaRowsCompanion(deviceId: Value(id)));
    }
    return id;
  }

  /// 读取同步元状态（无则初始化 deviceId）。
  Future<SyncMetaRow> ensureMeta() async {
    var row = await select(syncMetaRows).getSingleOrNull();
    if (row == null) {
      await ensureDeviceId();
      row = await select(syncMetaRows).getSingle();
    }
    return row;
  }

  /// 注销：清除所有业务与同步数据，仅保留 deviceId。
  Future<String> wipeForLogout() async {
    final meta = await ensureMeta();
    await transaction(() async {
      await delete(groupRows).go();
      await delete(vaultRows).go();
      await delete(profileRows).go();
      await delete(snippetRows).go();
      await delete(syncShadowRows).go();
      await delete(syncOutboxRows).go();
      await delete(syncFrozenRows).go();
      await delete(syncConflictRows).go();
      await (update(syncMetaRows)..where((t) => t.id.equals(0))).write(
        SyncMetaRowsCompanion(
          userId: const Value(null),
          cursor: const Value(0),
          epoch: const Value(1),
          initialized: const Value(false),
          generation: const Value(0),
        ),
      );
    });
    return meta.deviceId;
  }
}

import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:eizhu_mobile/app/providers.dart';
import 'package:eizhu_mobile/app/session.dart';
import 'package:eizhu_mobile/core/api/account_api.dart';
import 'package:eizhu_mobile/core/api/auth_service.dart';
import 'package:eizhu_mobile/core/api/token_store.dart';
import 'package:eizhu_mobile/core/models/entities.dart';
import 'package:eizhu_mobile/core/storage/database.dart';
import 'package:eizhu_mobile/core/storage/item_repository.dart';
import 'package:eizhu_mobile/core/storage/secure_store.dart';
import 'package:eizhu_mobile/features/common/data_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

SessionUser _user(int id) => SessionUser(
  id: id,
  email: 'user$id@example.com',
  storageUsed: 0,
  storageQuota: 1,
  emailVerified: true,
  verificationRequired: false,
);

GroupEntity _group(String id) =>
    GroupEntity(id: id, name: id, icon: '', sortOrder: 0, createdAt: '');

Future<void> _saveSession(SessionStore store, SessionUser user) async {
  await store.saveTokens(
    TokenResponse(
      accessToken: 'at',
      refreshToken: 'rt',
      expiresIn: 900,
      user: user,
    ),
    receivedAtEpoch: 0,
  );
  await store.saveDek(Uint8List(32), 'test-crypto-id');
}

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  test('升级后保留原账号空间，退出和换号切换到独立数据库', () async {
    final store = InMemorySecureStore();
    final sessions = SessionStore(store);
    final firstUser = _user(1);
    final secondUser = _user(2);
    await _saveSession(sessions, firstUser);
    final databases = <String, AppDatabase>{};
    final dio = Dio();
    final requests = <String>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options.path);
          handler.resolve(Response(requestOptions: options, statusCode: 204));
        },
      ),
    );
    addTearDown(() async {
      for (final db in databases.values) {
        await db.close();
      }
      dio.close();
    });
    final accountApi = AccountApi(dio);
    final container = ProviderContainer.test(
      overrides: [
        secureStoreProvider.overrideWithValue(store),
        apiBundleProvider.overrideWithValue(
          ApiBundle(
            dio: dio,
            accountApi: accountApi,
            authService: AuthService(api: accountApi, sessionStore: sessions),
          ),
        ),
        workspaceDatabaseProvider.overrideWith(
          (ref, name) => databases.putIfAbsent(
            name,
            () => AppDatabase(NativeDatabase.memory()),
          ),
        ),
      ],
    );
    final legacy = ItemRepository(
      container.read(workspaceDatabaseProvider(legacyWorkspace)),
    );
    await legacy.upsertEntity(ItemType.group, _group('旧账号分组'));
    final restored = Completer<SessionStatus>();
    final listener = container.listen(sessionControllerProvider, (_, status) {
      if (status.loaded && !restored.isCompleted) restored.complete(status);
    }, fireImmediately: true);
    final controller = container.read(sessionControllerProvider.notifier);
    expect((await restored.future).userId, firstUser.id);
    expect(container.read(workspaceProvider), legacyWorkspace);
    final groupsListener = container.listen(groupsProvider, (_, _) {});
    expect((await container.read(groupsProvider.future)).single.id, '旧账号分组');

    await controller.logout();
    expect(container.read(workspaceProvider), offlineWorkspace);
    expect(container.read(groupsProvider).asData?.value, isNull);
    expect(await container.read(groupsProvider.future), isEmpty);
    expect(await sessions.dek(), isNull);
    final offline = container.read(syncEngineProvider);
    await offline.queueLocalEdit(
      type: ItemType.group,
      itemId: '离线分组',
      entity: _group('离线分组'),
    );
    await offline.wake();
    expect(await offline.db.select(offline.db.syncOutboxRows).get(), isEmpty);
    expect(
      (await container.read(itemRepositoryProvider).listGroups()).single.id,
      '离线分组',
    );

    await controller.prepareLogin();
    await _saveSession(sessions, secondUser);
    await controller.onLogin(secondUser);
    expect(await container.read(groupsProvider.future), isEmpty);
    await controller.logout();
    expect((await container.read(groupsProvider.future)).single.id, '离线分组');

    await controller.prepareLogin();
    await _saveSession(sessions, firstUser);
    await controller.onLogin(firstUser);
    expect((await container.read(groupsProvider.future)).single.id, '旧账号分组');
    expect(requests, hasLength(2)); // 两次注销，未开启同步。
    await controller.logout();
    groupsListener.close();
    listener.close();
  });
}

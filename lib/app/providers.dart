import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show LazyDatabase;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/api/account_api.dart';
import '../core/api/api_client.dart';
import '../core/api/auth_service.dart';
import '../core/api/token_store.dart';
import '../core/storage/database.dart';
import '../core/storage/item_repository.dart';
import '../core/storage/secure_store.dart';
import '../core/sync/sse_client.dart';
import '../core/sync/sync_api.dart';
import '../core/sync/sync_engine.dart';

/// 系统安全存储（Keychain / Keystore）。
final Provider<SecureStore> secureStoreProvider =
    Provider<SecureStore>((ref) => FlutterSecureStore());

/// 会话存储（Token + DEK）。
final Provider<SessionStore> sessionStoreProvider =
    Provider<SessionStore>((ref) => SessionStore(ref.watch(secureStoreProvider)));

/// 本地数据库。
final Provider<AppDatabase> databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(_openConnection());
  ref.onDispose(db.close);
  return db;
});

/// 业务条目仓库。
final Provider<ItemRepository> itemRepositoryProvider =
    Provider<ItemRepository>((ref) => ItemRepository(ref.watch(databaseProvider)));

/// API 组合：dio / AccountApi / AuthService / SyncApi 共享一条刷新回调闭环。
class ApiBundle {
  final Dio dio;
  final AccountApi accountApi;
  final AuthService authService;

  const ApiBundle({
    required this.dio,
    required this.accountApi,
    required this.authService,
  });
}

final Provider<ApiBundle> apiBundleProvider = Provider<ApiBundle>((ref) {
  final sessionStore = ref.watch(sessionStoreProvider);
  // 拦截器的刷新回调晚绑定到 authService（Dio 先于 AuthService 构造）。
  AuthService? authService;
  final dio = buildDio(
    session: sessionStore,
    refresh: () => authService!.refreshTokens(),
  );
  final accountApi = AccountApi(dio);
  authService = AuthService(api: accountApi, sessionStore: sessionStore);
  return ApiBundle(
    dio: dio,
    accountApi: accountApi,
    authService: authService,
  );
});

/// 同步引擎。
final Provider<SyncEngine> syncEngineProvider = Provider<SyncEngine>((ref) {
  final bundle = ref.watch(apiBundleProvider);
  final engine = SyncEngine(
    db: ref.watch(databaseProvider),
    repo: ref.watch(itemRepositoryProvider),
    api: SyncApi(bundle.dio),
    session: ref.watch(sessionStoreProvider),
  );
  ref.onDispose(engine.stopPeriodicPolling);
  return engine;
});

final syncProgressProvider = StreamProvider<SyncProgress>((ref) {
  final progress = ref.watch(syncEngineProvider).progress;
  return Stream.multi((controller) {
    void publish() => controller.add(progress.value);
    progress.addListener(publish);
    controller.onCancel = () => progress.removeListener(publish);
    publish();
  });
});

/// 同步生命周期：登录后启动（SSE + 周期兜底），注销后停止。
class SyncCoordinator {
  final SyncEngine engine;
  final SseClient sse;

  SyncCoordinator({required this.engine, required SseClient sseClient})
      : sse = sseClient;

  void start() {
    engine.resume();
    engine.startPeriodicPolling();
    sse.start();
    unawaited(engine.wakeInBackground());
  }

  void stop() {
    engine.stopPeriodicPolling();
    sse.stop();
  }
}

final Provider<SyncCoordinator> syncCoordinatorProvider =
    Provider<SyncCoordinator>((ref) {
      final engine = ref.watch(syncEngineProvider);
      final bundle = ref.watch(apiBundleProvider);
      final sse = SseClient(
        dio: bundle.dio,
        tokenProvider: () => ref.watch(sessionStoreProvider).accessToken(),
        onWake: (_) => unawaited(engine.wakeInBackground()),
      );
      final coordinator = SyncCoordinator(engine: engine, sseClient: sse);
      ref.onDispose(coordinator.stop);
      return coordinator;
    });

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'eizhu.sqlite3'));
    return NativeDatabase.createInBackground(file);
  });
}

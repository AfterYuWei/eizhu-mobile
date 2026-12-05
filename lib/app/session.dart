import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/errors.dart';
import '../core/api/token_store.dart';
import '../features/terminal/session_registry.dart';
import 'providers.dart';

/// 会话判定结果。
class SessionStatus {
  final bool authenticated;
  final bool loaded; // 启动恢复是否完成（完成前路由不重定向）
  final int? userId;
  final String? email;

  const SessionStatus({
    required this.authenticated,
    required this.loaded,
    this.userId,
    this.email,
  });

  static const SessionStatus anonymous = SessionStatus(
    authenticated: false,
    loaded: true,
  );

  static const SessionStatus restoring = SessionStatus(
    authenticated: false,
    loaded: false,
  );
}

/// 会话控制器：启动时恢复会话；登录/注销后更新状态。
class SessionController extends Notifier<SessionStatus> {
  @override
  SessionStatus build() {
    _restore();
    return SessionStatus.restoring;
  }

  Future<void> _restore() async {
    final auth = ref.read(apiBundleProvider).authService;
    final user = await auth.restoreSession();
    if (user != null) {
      state = SessionStatus(
        authenticated: true,
        loaded: true,
        userId: user.id,
        email: user.email,
      );
      ref.read(syncCoordinatorProvider).start();
    } else {
      state = SessionStatus.anonymous;
    }
  }

  Future<void> onLogin(SessionUser user) async {
    state = SessionStatus(
      authenticated: true,
      loaded: true,
      userId: user.id,
      email: user.email,
    );
    ref.read(syncCoordinatorProvider).start();
  }

  Future<void> logout() async {
    // 注销即断开全部 SSH 会话（连接材料只在内存，随注册表清空）。
    ref.read(syncCoordinatorProvider).stop();
    await Future.wait([
      ref.read(sessionRegistryProvider.notifier).clearAll(),
      ref.read(syncEngineProvider).pause(),
    ]);
    final bundle = ref.read(apiBundleProvider);
    try {
      await bundle.authService.logout();
    } on ApiError {
      // 本地清理不受服务端注销失败影响。
    }
    final db = ref.read(databaseProvider);
    await db.wipeForLogout();
    state = SessionStatus.anonymous;
  }
}

final NotifierProvider<SessionController, SessionStatus> sessionControllerProvider =
    NotifierProvider<SessionController, SessionStatus>(SessionController.new);

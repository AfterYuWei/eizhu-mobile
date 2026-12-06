import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/token_store.dart';
import '../core/storage/secure_store.dart';
import '../features/common/data_providers.dart';
import '../features/terminal/session_registry.dart';
import 'providers.dart';

/// 会话判定结果。
class SessionStatus {
  final bool authenticated;
  final bool loaded;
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
  int? _legacyOwner;
  bool _loggingOut = false;

  @override
  SessionStatus build() {
    _restore();
    return SessionStatus.restoring;
  }

  Future<void> _restore() async {
    try {
      final auth = ref.read(apiBundleProvider).authService;
      await prepareLogin();
      final user = await auth.restoreSession();
      if (!ref.mounted) return;
      if (user != null) {
        _activate(user);
        return;
      }
    } catch (error) {
      debugPrint('[account] 恢复会话失败: ${error.runtimeType}');
    }
    if (ref.mounted) state = SessionStatus.anonymous;
  }

  Future<void> prepareLogin() async {
    final session = ref.read(sessionStoreProvider);
    // 旧版只有账号空间。在写入新会话前用原有身份标记旧库归属。
    var owner = await session.store.read(SecureKeys.legacyWorkspaceOwner);
    if (owner == null) {
      owner = (await session.userId())?.toString() ?? offlineWorkspace;
      await session.store.write(SecureKeys.legacyWorkspaceOwner, owner);
    }
    _legacyOwner = int.tryParse(owner);
  }

  Future<void> onLogin(SessionUser user) async {
    await ref.read(sessionRegistryProvider.notifier).clearAll();
    _activate(user);
  }

  void _activate(SessionUser user) {
    _switchWorkspace(
      user.id == _legacyOwner ? legacyWorkspace : 'account-${user.id}',
      SessionStatus(
        authenticated: true,
        loaded: true,
        userId: user.id,
        email: user.email,
      ),
    );
    unawaited(
      ref.read(syncCoordinatorProvider).start().catchError((Object error) {
        debugPrint('[sync] 启动失败: ${error.runtimeType}');
      }),
    );
  }

  void _switchWorkspace(String workspace, SessionStatus next) {
    ref.read(workspaceProvider.notifier).open(workspace);
    // 异步流重载时不保留上一空间的条目或同步状态。
    ref.invalidate(groupsProvider, asReload: true);
    ref.invalidate(profilesProvider, asReload: true);
    ref.invalidate(vaultsProvider, asReload: true);
    ref.invalidate(snippetsProvider, asReload: true);
    ref.invalidate(pendingCountProvider, asReload: true);
    ref.invalidate(conflictCountProvider, asReload: true);
    ref.invalidate(syncProgressProvider, asReload: true);
    ref.invalidate(syncInitializedProvider, asReload: true);
    state = next;
  }

  Future<void> logout() async {
    if (!state.authenticated || _loggingOut) return;
    _loggingOut = true;
    try {
      ref.read(syncCoordinatorProvider).stop();
      await Future.wait([
        ref.read(sessionRegistryProvider.notifier).clearAll(),
        ref.read(syncEngineProvider).pause(),
      ]);
      await ref.read(apiBundleProvider).authService.logout();
      _switchWorkspace(offlineWorkspace, SessionStatus.anonymous);
    } finally {
      _loggingOut = false;
    }
  }
}

final NotifierProvider<SessionController, SessionStatus> sessionControllerProvider =
    NotifierProvider<SessionController, SessionStatus>(SessionController.new);

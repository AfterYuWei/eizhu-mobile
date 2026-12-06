import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/login_page.dart';
import '../features/auth/register_page.dart';
import '../features/files/sftp_page.dart';
import '../features/home/home_page.dart';
import '../features/home/tablet_workspace.dart';
import '../features/snippets/snippets_view.dart';
import '../features/terminal/terminal_page.dart';
import 'providers.dart';
import 'session.dart';

/// 本地工作区始终可用。账号页面由设置打开。
GoRouter buildRouter(Ref ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    redirect: (context, state) {
      final status = ref.read(sessionControllerProvider);
      if (!status.loaded) return null; // 会话尚未判定，等待。
      final accountRoute =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      return status.authenticated && accountRoute ? '/' : null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => Consumer(
          builder: (context, ref, _) {
            final workspace = ref.watch(workspaceProvider);
            return LayoutBuilder(
              key: ValueKey(workspace),
              builder: (context, size) => usesTabletWorkspace(size)
                  ? const TabletWorkspace()
                  : const HomePage(),
            );
          },
        ),
        routes: [
          GoRoute(
            path: 'terminal/:profileId',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) {
              final id = state.pathParameters['profileId']!;
              return LayoutBuilder(
                builder: (context, size) =>
                    usesTabletWorkspace(size)
                    ? TabletWorkspace(terminalId: id)
                    : TerminalPage(key: ValueKey(id), profileId: id),
              );
            },
          ),
          GoRoute(
            path: 'files/:profileId',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) {
              final id = state.pathParameters['profileId']!;
              return LayoutBuilder(
                builder: (context, size) =>
                    usesTabletWorkspace(size)
                    ? TabletWorkspace(filesId: id)
                    : SftpPage(key: ValueKey(id), profileId: id),
              );
            },
          ),
          GoRoute(
            path: 'snippets',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => const SnippetsView(),
          ),
        ],
      ),
    ],
  );
}

final Provider<GoRouter> routerProvider = Provider<GoRouter>((ref) {
  final router = buildRouter(ref);
  ref.onDispose(router.dispose);
  // 会话状态变化时触发重定向评估。
  ref.listen<SessionStatus>(sessionControllerProvider, (_, _) => router.refresh());
  return router;
});

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

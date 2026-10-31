import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/login_page.dart';
import '../features/auth/register_page.dart';
import '../features/home/home_page.dart';
import '../features/snippets/snippets_view.dart';
import '../features/terminal/terminal_page.dart';
import 'session.dart';

/// 应用路由。登录态由 [SessionController] 驱动重定向。
GoRouter buildRouter(Ref ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    redirect: (context, state) {
      final status = ref.read(sessionControllerProvider);
      if (!status.loaded) return null; // 会话尚未判定，等待。
      final loggingIn = state.matchedLocation == '/login' ||
          state.matchedLocation.startsWith('/register');
      if (status.authenticated) {
        return loggingIn ? '/' : null;
      }
      return loggingIn ? null : '/login';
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
        builder: (context, state) => const HomePage(),
        routes: [
          GoRoute(
            path: 'terminal/:profileId',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => TerminalPage(
              profileId: state.pathParameters['profileId']!,
            ),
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

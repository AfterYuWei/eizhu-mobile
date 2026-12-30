import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/settings/app_settings.dart';
import '../core/ui/tokens.dart';
import '../core/ui/theme.dart';
import '../features/settings/update_notice.dart';
import 'router.dart';
import 'session.dart';

/// 应用根，应用设备或用户选择的浅色与深色主题。
class EizhuApp extends ConsumerWidget {
  const EizhuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final settings = ref.watch(appSettingsProvider);
    final loaded = ref.watch(sessionControllerProvider.select((s) => s.loaded));
    return MaterialApp.router(
      title: 'Eizhu',
      debugShowCheckedModeBanner: false,
      locale: settings.language.locale,
      theme: EizhuTheme.light(),
      darkTheme: EizhuTheme.dark(),
      themeMode: settings.themeMode,
      routerConfig: router,
      builder: (context, child) {
        if (loaded &&
            kReleaseMode &&
            defaultTargetPlatform == TargetPlatform.android &&
            child != null) {
          child = AutomaticUpdateCheck(child: child);
        }
        // 系统栏配色随主题（原生 edge-to-edge 由 MainActivity 开启，
        // 此处只负责运行时深浅切换；状态栏为不透明 chrome 色，
        // 避免 MIUI 给透明状态栏涂黑蒙层）。
        final p = EizhuPalette.of(context);
        final bool dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: p.chrome,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
            systemStatusBarContrastEnforced: false,
            systemNavigationBarColor: const Color(0x00000000),
            systemNavigationBarContrastEnforced: false,
            systemNavigationBarIconBrightness: dark
                ? Brightness.light
                : Brightness.dark,
          ),
          child: loaded
              ? child ?? const SizedBox.shrink()
              : const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
        );
      },
    );
  }
}

import 'package:eizhu_mobile/core/settings/app_settings.dart';
import 'package:eizhu_mobile/features/settings/appearance_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> pumpPage(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AppearancePage()),
      ),
    );
    await tester.pump(); // 等 appSettings 异步 _load 一轮
    return container;
  }

  testWidgets('渲染三张主题预览卡：跟随系统/浅色/深色', (tester) async {
    await pumpPage(tester);

    expect(find.text('跟随系统'), findsOneWidget);
    expect(find.text('浅色'), findsOneWidget);
    expect(find.text('深色'), findsOneWidget);
    // 默认主题为跟随系统：仅该卡有选中标记。
    expect(find.byIcon(LucideIcons.check), findsOneWidget);
  });

  testWidgets('点「深色」卡即时切换主题模式并勾选', (tester) async {
    final container = await pumpPage(tester);

    await tester.tap(find.text('深色'));
    await tester.pumpAndSettle();

    expect(container.read(appSettingsProvider).themeMode, ThemeMode.dark);
    expect(find.byIcon(LucideIcons.check), findsOneWidget);
  });
}

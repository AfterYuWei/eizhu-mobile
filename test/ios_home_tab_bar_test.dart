import 'package:eizhu_mobile/core/ui/widgets.dart';
import 'package:eizhu_mobile/features/common/data_providers.dart';
import 'package:eizhu_mobile/features/home/home_page.dart';
import 'package:eizhu_mobile/features/home/phone_navigation_dock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('iOS 原生底栏与主页横滑、主题双向同步', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final updates = <Object?>[];
    late MethodChannel channel;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method == 'create') {
        expect(call.arguments['viewType'], 'eizhu/home_tabs');
        channel = MethodChannel('eizhu/home_tabs/${call.arguments["id"]}');
        messenger.setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'update');
          updates.add(call.arguments);
          return null;
        });
      }
      return null;
    });
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith((ref) => Stream.value(const [])),
        groupsProvider.overrideWith((ref) => Stream.value(const [])),
        vaultsProvider.overrideWith((ref) => Stream.value(const [])),
      ],
    );
    addTearDown(container.dispose);
    Widget app(ThemeData theme) => UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: theme, home: const HomePage()),
    );
    await tester.pumpWidget(app(EizhuTheme.light()));
    await tester.pumpAndSettle();
    expect(find.byType(PhoneNavigationDock), findsNothing);
    final bar = tester.widget<UiKitView>(find.byType(UiKitView));
    expect(bar.creationParams['labels'], ['服务器', '会话', '凭据', '设置']);
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(const MethodCall('select', 1)),
      null,
    );
    await tester.pumpAndSettle();
    expect(find.text('暂无会话'), findsOneWidget);
    expect(updates.last, {'selectedIndex': 1, 'dark': false});
    await tester.drag(find.byType(PageView), const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(updates.last, {'selectedIndex': 0, 'dark': false});
    await tester.pumpWidget(app(EizhuTheme.dark()));
    await tester.pumpAndSettle();
    expect(updates.last, {'selectedIndex': 0, 'dark': true});
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}

import 'dart:ui' as ui;

import 'package:eizhu_mobile/app/providers.dart';
import 'package:eizhu_mobile/app/router.dart';
import 'package:eizhu_mobile/app/session.dart';
import 'package:eizhu_mobile/core/models/entities.dart';
import 'package:eizhu_mobile/core/storage/item_repository.dart';
import 'package:eizhu_mobile/core/storage/secure_store.dart';
import 'package:eizhu_mobile/core/sync/sync_engine.dart';
import 'package:eizhu_mobile/core/ui/widgets.dart';
import 'package:eizhu_mobile/features/common/data_providers.dart';
import 'package:eizhu_mobile/features/credentials/private_key_field.dart';
import 'package:eizhu_mobile/features/files/sftp_page.dart';
import 'package:eizhu_mobile/features/home/home_page.dart';
import 'package:eizhu_mobile/features/home/phone_navigation_dock.dart';
import 'package:eizhu_mobile/features/home/tablet_workspace.dart';
import 'package:eizhu_mobile/features/terminal/session_registry.dart';
import 'package:eizhu_mobile/features/terminal/ssh_session.dart';
import 'package:eizhu_mobile/features/terminal/terminal_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xterm/core.dart';

class _SignedIn extends SessionController {
  @override
  SessionStatus build() =>
      const SessionStatus(authenticated: true, loaded: true);
}

class _Offline extends SessionController {
  @override
  SessionStatus build() => SessionStatus.anonymous;
}

class _VaultRepository extends Fake implements ItemRepository {
  _VaultRepository(this.lookup);

  final Future<VaultEntity?> Function(String) lookup;

  @override
  Future<VaultEntity?> getVault(String id) => lookup(id);
}

class _Sessions extends SessionRegistry {
  final opened = <String>[];

  @override
  Future<void> open(String profileId) async {
    if (state.any((current) => current.profileId == profileId)) return;
    opened.add(profileId);
    state = [
      ActiveSession(
        profileId: profileId,
        session: SshSession(InMemorySecureStore()),
        terminal: Terminal()..write('output for $profileId'),
        status: SshSessionStatus.connected,
        startedAt: DateTime.now(),
      ),
      ...state,
    ];
  }
}

ProfileEntity _profile(String id) => ProfileEntity(
  id: id,
  name: id,
  host: '$id.example',
  port: 22,
  username: 'ops',
  authType: AuthType.password,
  tags: const [],
  options: '',
  note: '',
  sortOrder: 0,
  createdAt: '',
  updatedAt: '',
);

void main() {
  group('SSH 引用凭据', () {
    Future<SessionRegistry> registry(
      Future<VaultEntity?> Function(String) lookup,
    ) async {
      final profile = _profile('server')
          .copyWith(authType: AuthType.vault, vaultId: 'key');
      final container = ProviderContainer.test(
        overrides: [
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          profilesProvider.overrideWith((ref) => Stream.value([profile])),
          itemRepositoryProvider.overrideWithValue(_VaultRepository(lookup)),
        ],
      );
      container.listen(profilesProvider, (_, _) {});
      await container.read(profilesProvider.future);
      return container.read(sessionRegistryProvider.notifier);
    }

    test('首次连接等待凭据加载后再检查私钥', () async {
      // 缺少私钥使认证在本地结束，避免发起网络连接。
      final sessions = await registry(
        (id) async => id != 'key'
            ? null
            : const VaultEntity(
                id: 'key',
                name: 'test',
                type: VaultType.privateKey,
                username: 'ops',
                remark: '',
                fingerprint: '',
                createdAt: '',
                updatedAt: '',
              ),
      );
      final opening = sessions.open('server');
      expect(sessions.get('server')?.status, SshSessionStatus.connecting);
      await opening;
      expect(sessions.get('server')?.error, '凭据缺少私钥');
    });

    test('加载完成后未匹配到 ID 才提示不存在', () async {
      final sessions = await registry((_) async => null);
      await sessions.open('server');
      expect(sessions.get('server')?.error, '引用的凭据不存在');
    });

    test('凭据读取异常提示重试', () async {
      final sessions = await registry(
        (_) async => throw StateError('read failed'),
      );
      await sessions.open('server');
      expect(sessions.get('server')?.error, '凭据加载失败，请重试');
    });
  });

  testWidgets('未登录时可打开 Pad 终端，并在切换窄屏后保留会话', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(1000, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final sessions = _Sessions();
    final container = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWith(_Offline.new),
        sessionRegistryProvider.overrideWith(() => sessions),
        profilesProvider.overrideWith(
          (ref) => Stream.value([
            _profile('Alpha'),
            _profile('Beta').copyWith(
              options: '{"proxy":{"type":"jump","jump_profile_id":""}}',
            ),
          ]),
        ),
        groupsProvider.overrideWith((ref) => Stream.value(const [])),
        syncProgressProvider.overrideWith(
          (ref) => Stream.value(const SyncProgress(SyncPhase.complete)),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: EizhuTheme.light(),
          routerConfig: container.read(routerProvider),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TabletWorkspace), findsOneWidget);
    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    final previous = container.read(sessionRegistryProvider).single;
    expect(find.byType(TerminalPage), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Beta'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('关闭 Alpha'), findsOneWidget);
    await tester.tap(find.byTooltip('浏览文件'));
    await tester.pumpAndSettle();
    expect(tester.widget<SftpPage>(find.byType(SftpPage)).embedded, isTrue);
    expect(find.textContaining('未选择跳板机服务器'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Alpha'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TerminalPage>(find.byType(TerminalPage)).profileId,
      'Alpha',
    );
    expect(
      container.read(sessionRegistryProvider).last.terminal,
      same(previous.terminal),
    );

    await tester.binding.setSurfaceSize(const Size(450, 760));
    await tester.pumpAndSettle();
    expect(find.byType(TabletWorkspace), findsNothing);
    expect(
      tester.widget<TerminalPage>(find.byType(TerminalPage)).profileId,
      'Alpha',
    );
    expect(
      tester.widget<TerminalPage>(find.byType(TerminalPage)).embedded,
      isFalse,
    );
    expect(sessions.opened, ['Alpha', 'Beta']);

    await tester.binding.setSurfaceSize(const Size(820, 390));
    container.read(routerProvider).go('/');
    await tester.pumpAndSettle();
    expect(find.byType(TabletWorkspace), findsNothing);
    expect(find.byType(PhoneNavigationDock), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Beta');
    await tester.pumpAndSettle();
    expect(find.text('Alpha'), findsNothing);
    await tester.tap(find.byTooltip('服务器操作'));
    await tester.pumpAndSettle();
    expect(find.text('浏览文件'), findsOneWidget);
    container.read(routerProvider).go('/login');
    await tester.pumpAndSettle();
    expect(find.text('登录 Eizhu'), findsOneWidget);
    await tester.ensureVisible(find.text('继续离线使用'));
    await tester.tap(find.text('继续离线使用'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('手机悬浮底栏跟随点按、拖动和页面横滑，并避开键盘', (tester) async {
    final supportsRefraction = ui.ImageFilter.isShaderFilterSupported;
    if (supportsRefraction) {
      await tester.runAsync(
        () => Future.wait([
          ui.FragmentProgram.fromAsset('assets/shaders/phone_dock.frag'),
          ui.FragmentProgram.fromAsset('assets/shaders/phone_dock_tabs.frag'),
        ]),
      );
    }
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(390, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final container = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWith(_SignedIn.new),
        profilesProvider.overrideWith(
          (ref) => Stream.value(List.generate(14, (i) => _profile('Host $i'))),
        ),
        groupsProvider.overrideWith((ref) => Stream.value(const [])),
        vaultsProvider.overrideWith((ref) => Stream.value(const [])),
        pendingCountProvider.overrideWith((ref) => Stream.value(0)),
        conflictCountProvider.overrideWith((ref) => Stream.value(0)),
        syncInitializedProvider.overrideWith((ref) => Stream.value(true)),
        syncProgressProvider.overrideWith(
          (ref) => Stream.value(const SyncProgress(SyncPhase.complete)),
        ),
      ],
    );
    addTearDown(container.dispose);
    final viewInsets = ValueNotifier(EdgeInsets.zero);
    addTearDown(viewInsets.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: EizhuTheme.light(),
          builder: (context, child) => ValueListenableBuilder(
            valueListenable: viewInsets,
            builder: (context, insets, _) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: EdgeInsets.only(bottom: insets.bottom == 0 ? 34 : 0),
                viewInsets: insets,
              ),
              child: child!,
            ),
          ),
          home: const HomePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final dock = find.byType(PhoneNavigationDock);
    final glass = find.descendant(
      of: dock,
      matching: find.byType(BackdropFilter),
    );
    final surface = find.descendant(
      of: glass,
      matching: find.byType(CustomPaint),
    );
    void expectSelectionInset({required bool left}) {
      final size = tester.getSize(surface);
      Offset fromEdge(double distance) =>
          Offset(left ? distance : size.width - distance, size.height / 2);
      expect(
        surface,
        paints
          ..path()
          ..path()
          ..path(includes: [fromEdge(4.5)], excludes: [fromEdge(3.5)]),
      );
    }

    final tabLayer = find.descendant(
      of: dock,
      matching: find.byType(ImageFiltered),
    );
    bool tabsRefract() => tester.widget<ImageFiltered>(tabLayer).enabled;
    expect(tabsRefract(), isFalse);
    Finder tab(String label) =>
        find.descendant(of: dock, matching: find.text(label));
    int selectedTab() => tester.widget<PhoneNavigationDock>(dock).selectedIndex;
    final dockBounds = tester.getRect(glass);
    expect(dockBounds.bottom, 720 - 34);
    expect(dockBounds.width, lessThan(390));
    expect(
      tester.getRect(find.byType(PageView)).bottom,
      greaterThan(dockBounds.bottom),
    );
    expect(
      tester.getRect(find.byType(FloatingActionButton)).bottom,
      lessThan(dockBounds.top),
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -1700));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Host 13')).bottom,
      lessThan(dockBounds.top),
    );

    await tester.tap(tab('会话'));
    await tester.pumpAndSettle();
    expect(selectedTab(), 1);
    expect(
      tester.getSemantics(tab('会话')),
      isSemantics(label: '会话', isSelected: true, hasTapAction: true),
    );
    expect(find.text('暂无会话'), findsOneWidget);

    final clip = find
        .ancestor(of: glass, matching: find.byType(ClipPath))
        .first;
    Rect glassOutline() => tester
        .widget<ClipPath>(clip)
        .clipper!
        .getClip(tester.getSize(clip))
        .getBounds();
    final restingOutline = glassOutline();
    final press = await tester.startGesture(tester.getCenter(tab('会话')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(glassOutline().height, greaterThan(restingOutline.height));
    expect(tabsRefract(), supportsRefraction);
    expect(selectedTab(), 1);
    await press.moveTo(tester.getCenter(tab('设置')));
    await tester.pump();
    expect(selectedTab(), 1);
    await press.up();
    await tester.pumpAndSettle();
    expect(glassOutline().height, closeTo(restingOutline.height, 0.01));
    expect(tabsRefract(), isFalse);
    expect(selectedTab(), 3);
    expect(find.text('外观'), findsOneWidget);
    expectSelectionInset(left: false);

    await tester.binding.setSurfaceSize(const Size(320, 720));
    await tester.pumpAndSettle();
    expectSelectionInset(left: false);

    await tester.dragFrom(const Offset(72, 280), const Offset(260, 0));
    await tester.pumpAndSettle();
    expect(selectedTab(), 2);
    expect(find.text('暂无凭据'), findsOneWidget);
    expect(
      tester.getRect(find.byType(FloatingActionButton)).bottom,
      lessThan(dockBounds.top),
    );

    await tester.tap(tab('服务器'));
    await tester.pumpAndSettle();
    expectSelectionInset(left: true);
    await tester.tap(find.byType(TextField));
    viewInsets.value = const EdgeInsets.only(bottom: 300);
    await tester.pumpAndSettle();
    expect(dock, findsNothing);
    viewInsets.value = EdgeInsets.zero;
    await tester.pumpAndSettle();
    expect(selectedTab(), 0);
  });

  testWidgets('保存的私钥默认隐藏，显示后允许多行编辑', (tester) async {
    final controller = TextEditingController(text: 'first\nsecond');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: EizhuTheme.light(),
        home: Scaffold(
          body: PrivateKeyField(controller: controller, enabled: true),
        ),
      ),
    );
    expect(find.byType(EditableText), findsNothing);
    await tester.tap(find.text('显示已保存的私钥'));
    await tester.pump();
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.obscureText, isFalse);
    expect(field.maxLines, greaterThan(1));
    expect(field.controller.text, 'first\nsecond');
  });

  testWidgets('密码可显隐，显示时仍关闭输入建议', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: EizhuTheme.light(),
        home: const Scaffold(
          body: EzTextField(obscure: true, obscureToggle: true),
        ),
      ),
    );
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).obscureText,
      isTrue,
    );
    await tester.tap(find.byTooltip('显示密码'));
    await tester.pump();
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.obscureText, isFalse);
    expect(field.enableSuggestions, isFalse);
  });

  test('SSH 接受直连、合法跳板与代理配置，并拦截残缺代理配置', () {
    final profile = _profile('Alpha');
    expect(
      resolveSshAuth(profile.copyWith(options: '{"proxy":{"type":"direct"}}'))
          .username,
      'ops',
    );
    expect(
      resolveSshAuth(
        profile.copyWith(
          options: '{"proxy":{"type":"jump","jump_profile_id":"Beta"}}',
        ),
      ).username,
      'ops',
    );
    expect(
      () => resolveSshAuth(
        profile.copyWith(
          options: '{"proxy":{"type":"jump","jump_profile_id":""}}',
        ),
      ),
      throwsA(isA<SshConnectException>()),
    );
    expect(
      () => resolveSshAuth(
        profile.copyWith(
          options: '{"proxy":{"type":"socks5","host":"","port":1080}}',
        ),
      ),
      throwsA(isA<SshConnectException>()),
    );
  });
}

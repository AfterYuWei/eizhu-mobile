import 'package:eizhu_mobile/app/session.dart';
import 'package:eizhu_mobile/core/models/entities.dart';
import 'package:eizhu_mobile/core/settings/app_settings.dart';
import 'package:eizhu_mobile/core/storage/secure_store.dart';
import 'package:eizhu_mobile/core/ui/widgets.dart';
import 'package:eizhu_mobile/features/common/data_providers.dart';
import 'package:eizhu_mobile/features/servers/servers_view.dart';
import 'package:eizhu_mobile/features/settings/account_page.dart';
import 'package:eizhu_mobile/features/settings/sync_page.dart';
import 'package:eizhu_mobile/features/settings/terminal_settings_page.dart';
import 'package:eizhu_mobile/features/terminal/host_key_review.dart';
import 'package:eizhu_mobile/features/terminal/session_registry.dart';
import 'package:eizhu_mobile/features/terminal/ssh_session.dart';
import 'package:eizhu_mobile/features/terminal/terminal_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xterm/core.dart';

class _OfflineSession extends SessionController {
  @override
  SessionStatus build() => SessionStatus.anonymous;
}

class _FakeSshSession extends SshSession {
  _FakeSshSession() : super(InMemorySecureStore());

  final sent = <String>[];

  @override
  void write(String text) => sent.add(text);
}

class _ConnectedRegistry extends SessionRegistry {
  _ConnectedRegistry(this.fakeSession);

  final _FakeSshSession fakeSession;

  @override
  List<ActiveSession> build() => [
    ActiveSession(
      profileId: 'p1',
      session: fakeSession,
      terminal: Terminal(),
      status: SshSessionStatus.connected,
      startedAt: DateTime(2026),
    ),
  ];

  @override
  Future<void> open(String profileId) async {}
}

ProfileEntity _profile(String id, {String? groupId}) => ProfileEntity(
  id: id,
  name: 'Prod-01',
  host: '10.0.1.10',
  port: 22,
  username: 'ops',
  authType: AuthType.password,
  groupId: groupId,
  tags: const [],
  options: '',
  note: '',
  sortOrder: 0,
  createdAt: '',
  updatedAt: '',
);

void main() {
  testWidgets('mono 输入框禁用自动纠错与智能标点，避免命令被改写', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: EizhuTheme.light(),
        home: const Scaffold(body: EzTextField(mono: true, label: '命令内容')),
      ),
    );
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.autocorrect, isFalse);
    expect(editable.enableSuggestions, isFalse);
    expect(editable.smartDashesType, SmartDashesType.disabled);
    expect(editable.smartQuotesType, SmartQuotesType.disabled);
  });

  testWidgets('所属分组被删除的服务器自动回显在未分组列表，不会丢失', (tester) async {
    final search = ValueNotifier<String>('');
    addTearDown(search.dispose);
    final container = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWith(_OfflineSession.new),
        profilesProvider.overrideWith(
          (ref) => Stream.value([_profile('p1', groupId: 'deleted-group')]),
        ),
        groupsProvider.overrideWith((ref) => Stream.value(const [])),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: EizhuTheme.light(),
          home: ServersView(search: search),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Prod-01'), findsOneWidget);
  });

  testWidgets('终端支持一键发送命令片段与切换 CTRL 组合键', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final fakeSession = _FakeSshSession();
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith((ref) => Stream.value([_profile('p1')])),
        groupsProvider.overrideWith((ref) => Stream.value(const [])),
        snippetsProvider.overrideWith(
          (ref) => Stream.value(const [
            SnippetEntity(
              id: 's1',
              name: '查看磁盘',
              content: 'df -h',
              description: '查看根分区用量',
              tags: [],
              isGlobal: true,
              createdAt: '',
              updatedAt: '',
            ),
          ]),
        ),
        sessionRegistryProvider.overrideWith(
          () => _ConnectedRegistry(fakeSession),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: EizhuTheme.light(),
          home: const TerminalPage(profileId: 'p1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 打开命令片段弹层并一键发送执行。
    await tester.tap(find.byTooltip('命令片段'));
    await tester.pumpAndSettle();
    expect(find.text('查看磁盘'), findsOneWidget);
    await tester.tap(find.text('查看磁盘'));
    await tester.pumpAndSettle();
    expect(fakeSession.sent, ['df -h\n']);

    // 仅插入（不自动回车）。
    await tester.tap(find.byTooltip('命令片段'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('仅插入（不自动回车）'));
    await tester.pumpAndSettle();
    expect(fakeSession.sent.last, 'df -h');

    // 切换 CTRL 模式并发送 ^L 清屏。
    await tester.tap(find.text('CTRL'));
    await tester.pumpAndSettle();
    expect(find.text('^L'), findsOneWidget);
    await tester.tap(find.text('^L'));
    await tester.pumpAndSettle();
    expect(fakeSession.sent.last, '\x0c');
  });

  testWidgets('终端设置页支持切换独立画布配色并持久化', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(appSettingsProvider.notifier).loaded;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: EizhuTheme.light(),
          home: const TerminalSettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      container.read(appSettingsProvider).terminalTheme,
      TerminalThemePreference.system,
    );
    await tester.tap(find.text('始终深色'));
    await tester.pumpAndSettle();
    expect(
      container.read(appSettingsProvider).terminalTheme,
      TerminalThemePreference.dark,
    );
  });

  testWidgets('浅色应用开启终端始终深色时，终端页内部主题同步为深色', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final fakeSession = _FakeSshSession();
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith((ref) => Stream.value([_profile('p1')])),
        groupsProvider.overrideWith((ref) => Stream.value(const [])),
        snippetsProvider.overrideWith((ref) => Stream.value(const [])),
        sessionRegistryProvider.overrideWith(
          () => _ConnectedRegistry(fakeSession),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container
        .read(appSettingsProvider.notifier)
        .setTerminalTheme(TerminalThemePreference.dark);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: EizhuTheme.light(),
          home: const TerminalPage(profileId: 'p1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scaffoldContext = tester.element(find.byType(Scaffold));
    expect(Theme.of(scaffoldContext).brightness, Brightness.dark);
  });

  testWidgets('离线状态下账号页与云同步页提供明确登录与注册入口', (tester) async {
    final container = ProviderContainer(
      overrides: [sessionControllerProvider.overrideWith(_OfflineSession.new)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: EizhuTheme.light(),
          home: const AccountPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, '登录账号'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '注册新账号'), findsOneWidget);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: EizhuTheme.light(), home: const SyncPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, '登录并开启云同步'), findsOneWidget);
  });

  testWidgets('主机指纹核对卡片区分首次验证与指纹变更拦截', (tester) async {
    final firstIssue = SshHostKeyException(
      '10.0.1.10',
      22,
      'ssh-ed25519',
      'SHA256:abcdef123456',
      null,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: EizhuTheme.light(),
        home: Scaffold(
          body: HostKeyReview(issue: firstIssue, onTrust: () async {}),
        ),
      ),
    );
    expect(find.text('信任并连接'), findsOneWidget);
    expect(find.byTooltip('复制指纹'), findsOneWidget);

    final changedIssue = SshHostKeyException(
      '10.0.1.10',
      22,
      'ssh-ed25519',
      'SHA256:newfingerprint',
      'SHA256:oldfingerprint',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: EizhuTheme.light(),
        home: Scaffold(
          body: HostKeyReview(issue: changedIssue, onTrust: () async {}),
        ),
      ),
    );
    expect(find.text('信任并连接'), findsNothing);
    expect(find.text('已保存的指纹'), findsOneWidget);
    expect(find.textContaining('连接已自动拦截'), findsOneWidget);
  });
}

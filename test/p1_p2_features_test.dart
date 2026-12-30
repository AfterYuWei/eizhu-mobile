import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';
import 'package:eizhu_mobile/core/models/entities.dart';
import 'package:eizhu_mobile/core/settings/app_settings.dart';
import 'package:eizhu_mobile/core/storage/secure_store.dart';
import 'package:eizhu_mobile/core/ui/widgets.dart';
import 'package:eizhu_mobile/features/common/data_providers.dart';
import 'package:eizhu_mobile/features/credentials/ssh_key_generator.dart';
import 'package:eizhu_mobile/features/servers/quick_connect_sheet.dart';
import 'package:eizhu_mobile/features/servers/ssh_config_import.dart';
import 'package:eizhu_mobile/features/settings/appearance_page.dart';
import 'package:eizhu_mobile/features/settings/terminal_settings_page.dart';
import 'package:eizhu_mobile/features/terminal/session_registry.dart';
import 'package:eizhu_mobile/features/terminal/ssh_proxy.dart';
import 'package:eizhu_mobile/features/terminal/ssh_session.dart';
import 'package:eizhu_mobile/features/terminal/terminal_page.dart';
import 'package:eizhu_mobile/features/terminal/terminal_themes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xterm/core.dart';

class _SearchRegistry extends SessionRegistry {
  _SearchRegistry(this.terminal);

  final Terminal terminal;

  @override
  List<ActiveSession> build() => [
    ActiveSession(
      profileId: 'p1',
      session: SshSession(InMemorySecureStore()),
      terminal: terminal,
      status: SshSessionStatus.connected,
      startedAt: DateTime(2026),
    ),
  ];

  @override
  Future<void> open(String profileId) async {}
}

void main() {
  test('SshKeyGenerator 生成的标准 OpenSSH Ed25519 私钥可被 dartssh2 解析', () async {
    final pair = await SshKeyGenerator.generateEd25519(comment: 'qa@eizhu');
    expect(
      pair.privateKeyPem,
      startsWith('-----BEGIN OPENSSH PRIVATE KEY-----'),
    );
    expect(pair.publicKey, startsWith('ssh-ed25519 '));
    expect(pair.publicKey, endsWith(' qa@eizhu'));
    expect(pair.fingerprint, startsWith('SHA256:'));

    final parsed = SSHKeyPair.fromPem(pair.privateKeyPem);
    expect(parsed, hasLength(1));
    expect(parsed.single.type, 'ssh-ed25519');
  });

  test('SshProxyConfig 解析并保留桌面端未知 options 字段', () {
    const raw =
        '{"custom":"keep","proxy":{"type":"jump","jump_profile_id":"bastion-1"}}';
    final cfg = SshProxyConfig.fromOptions(raw);
    expect(cfg.type, SshProxyType.jump);
    expect(cfg.jumpProfileId, 'bastion-1');

    final updated = const SshProxyConfig(
      type: SshProxyType.socks5,
      host: '127.0.0.1',
      port: 1080,
      username: 'ops',
    ).mergeIntoOptions(raw);
    final decoded = jsonDecode(updated) as Map<String, dynamic>;
    expect(decoded['custom'], 'keep');
    expect((decoded['proxy'] as Map)['type'], 'socks5');
    expect((decoded['proxy'] as Map)['port'], 1080);

    final direct = const SshProxyConfig().mergeIntoOptions(updated);
    final directDecoded = jsonDecode(direct) as Map<String, dynamic>;
    expect(directDecoded['custom'], 'keep');
    expect(directDecoded.containsKey('proxy'), isFalse);
  });

  test('connectHttpProxy 完成 HTTP CONNECT 握手并转发后续字节', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((client) async {
      final req = await client.first;
      final text = utf8.decode(req);
      expect(text, contains('CONNECT target.local:22 HTTP/1.1'));
      expect(text, contains('Proxy-Authorization: Basic '));
      client.add(
        utf8.encode(
          'HTTP/1.1 200 Connection Established\r\n\r\nSSH-2.0-Test\r\n',
        ),
      );
      await client.flush();
    });

    final sock = await connectHttpProxy(
      proxyHost: '127.0.0.1',
      proxyPort: server.port,
      targetHost: 'target.local',
      targetPort: 22,
      username: 'alice',
      password: 'secret',
    );
    addTearDown(sock.close);
    final banner = utf8.decode(await sock.stream.first);
    expect(banner, 'SSH-2.0-Test\r\n');
  });

  test('connectSocks5Proxy 完成 RFC1928/1929 认证握手并转发后续字节', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((client) async {
      final iter = StreamIterator(client);
      await iter.moveNext();
      expect(iter.current.take(2), [0x05, 0x02]); // 2 methods
      client.add([0x05, 0x02]); // select user/pass
      await client.flush();

      await iter.moveNext();
      expect(iter.current[0], 0x01); // subnegotiation v1
      client.add([0x01, 0x00]); // auth ok
      await client.flush();

      await iter.moveNext();
      expect(iter.current[0], 0x05);
      expect(iter.current[1], 0x01); // CONNECT
      client.add([
        0x05,
        0x00,
        0x00,
        0x01,
        127,
        0,
        0,
        1,
        0,
        22,
        ...utf8.encode('OK'),
      ]);
      await client.flush();
    });

    final sock = await connectSocks5Proxy(
      proxyHost: '127.0.0.1',
      proxyPort: server.port,
      targetHost: '10.0.0.8',
      targetPort: 22,
      username: 'u',
      password: 'p',
    );
    addTearDown(sock.close);
    final payload = utf8.decode(await sock.stream.first);
    expect(payload, 'OK');
  });

  test('parseSshConfig 正确解析多主机、ProxyJump 并忽略通配符与注释', () {
    const sample = '''
# 全局配置跳过
Host *
  ServerAliveInterval 60

Host bastion
  HostName 203.0.113.10
  User ec2-user
  Port 2222

Host app-prod
  HostName 10.0.2.15 # 内网地址
  User ubuntu
  ProxyJump bastion
''';
    final hosts = parseSshConfig(sample);
    expect(hosts, hasLength(2));
    expect(hosts[0].alias, 'bastion');
    expect(hosts[0].hostName, '203.0.113.10');
    expect(hosts[0].user, 'ec2-user');
    expect(hosts[0].port, 2222);

    expect(hosts[1].alias, 'app-prod');
    expect(hosts[1].hostName, '10.0.2.15');
    expect(hosts[1].user, 'ubuntu');
    expect(hosts[1].proxyJump, 'bastion');
  });

  test('parseQuickConnectTarget 支持常见 SSH 地址格式', () {
    expect(parseQuickConnectTarget('ubuntu@10.0.1.5:2222'), (
      username: 'ubuntu',
      host: '10.0.1.5',
      port: 2222,
    ));
    expect(parseQuickConnectTarget('ssh root@example.com'), (
      username: 'root',
      host: 'example.com',
      port: 22,
    ));
    expect(parseQuickConnectTarget('[::1]:2200'), (
      username: 'root',
      host: '::1',
      port: 2200,
    ));
    expect(parseQuickConnectTarget('bad:99999'), isNull);
  });

  testWidgets('终端内搜索可匹配输出并显示计数', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final terminal = Terminal()
      ..write('alpha server ready\r\nerror: disk full\r\nerror: retry\r\n');
    final profile = const ProfileEntity(
      id: 'p1',
      name: 'Node-1',
      host: '10.0.0.1',
      port: 22,
      username: 'ops',
      authType: AuthType.password,
      tags: [],
      options: '',
      note: '',
      sortOrder: 0,
      createdAt: '',
      updatedAt: '',
    );
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith((ref) => Stream.value([profile])),
        groupsProvider.overrideWith((ref) => Stream.value(const [])),
        snippetsProvider.overrideWith((ref) => Stream.value(const [])),
        sessionRegistryProvider.overrideWith(() => _SearchRegistry(terminal)),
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

    await tester.tap(find.byTooltip('搜索输出'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'error');
    await tester.pumpAndSettle();
    expect(find.text('2/2'), findsOneWidget);
    // 搜索命中高亮时不应出现蓝色选区液滴手柄。
    expect(find.byKey(const ValueKey('sel-handle-start')), findsNothing);
    expect(find.byKey(const ValueKey('sel-handle-end')), findsNothing);

    await tester.tap(find.byTooltip('上一处'));
    await tester.pumpAndSettle();
    expect(find.text('1/2'), findsOneWidget);
  });

  testWidgets('软键盘弹起时终端快捷工具栏上移到键盘上方，且深色终端下命令片段弹层继承深色主题', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final terminal = Terminal()..write('root@box:~# ');
    final profile = const ProfileEntity(
      id: 'p1',
      name: 'Node-1',
      host: '10.0.0.1',
      port: 22,
      username: 'ops',
      authType: AuthType.password,
      tags: [],
      options: '',
      note: '',
      sortOrder: 0,
      createdAt: '',
      updatedAt: '',
    );
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith((ref) => Stream.value([profile])),
        groupsProvider.overrideWith((ref) => Stream.value(const [])),
        snippetsProvider.overrideWith((ref) => Stream.value(const [])),
        sessionRegistryProvider.overrideWith(() => _SearchRegistry(terminal)),
      ],
    );
    addTearDown(container.dispose);
    await container
        .read(appSettingsProvider.notifier)
        .setTerminalTheme(TerminalThemePreference.dark);

    // 模拟 300px 高的软键盘弹起（总屏高 600px）。
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: EizhuTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(viewInsets: const EdgeInsets.only(bottom: 300)),
            child: child!,
          ),
          home: const TerminalPage(profileId: 'p1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final ctrlRect = tester.getRect(find.text('CTRL'));
    expect(ctrlRect.bottom, lessThanOrEqualTo(300));
    expect(find.byTooltip('收起键盘'), findsOneWidget);

    // 打开命令片段弹层应随深色终端保持深色主题。
    await tester.tap(find.byTooltip('命令片段'));
    await tester.pumpAndSettle();
    final sheetTitle = tester.element(find.text('还没有保存命令片段'));
    expect(Theme.of(sheetTitle).brightness, Brightness.dark);
  });

  testWidgets('终端配色方案、自动重连开关与双语设置均可切换并持久化', (tester) async {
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

    await tester.tap(find.text('Catppuccin'));
    await tester.pumpAndSettle();
    expect(
      container.read(appSettingsProvider).terminalScheme,
      TerminalColorSchemeId.catppuccinMocha,
    );

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(container.read(appSettingsProvider).autoReconnect, isFalse);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: EizhuTheme.light(),
          home: const AppearancePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(container.read(appSettingsProvider).language, AppLanguage.en);
    expect(find.text('Appearance'), findsOneWidget);
  });
}

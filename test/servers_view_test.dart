import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eizhu_mobile/app/session.dart';
import 'package:eizhu_mobile/core/models/entities.dart';
import 'package:eizhu_mobile/core/ui/theme.dart';
import 'package:eizhu_mobile/features/common/data_providers.dart';
import 'package:eizhu_mobile/features/servers/group_detail_page.dart';
import 'package:eizhu_mobile/features/servers/servers_view.dart';

SessionStatus _authed() => const SessionStatus(
      authenticated: true,
      loaded: true,
      userId: 1,
      email: 'test@eizhu.dev',
    );

class _FakeSession extends SessionController {
  @override
  SessionStatus build() => _authed();
}

ProfileEntity _profile(String id, String name,
        {String? groupId, String? icon, String host = '10.0.0.1'}) =>
    ProfileEntity(
      id: id,
      name: name,
      host: host,
      port: 22,
      username: 'root',
      authType: AuthType.password,
      icon: icon,
      groupId: groupId,
      tags: const [],
      options: '',
      note: '',
      sortOrder: 0,
      createdAt: '',
      updatedAt: '',
    );

GroupEntity _group(String id, String name, {String? parentId}) => GroupEntity(
      id: id,
      name: name,
      parentId: parentId,
      icon: '',
      sortOrder: 0,
      createdAt: '',
    );

Future<ProviderContainer> _pump(WidgetTester tester,
    {required List<ProfileEntity> profiles,
    required List<GroupEntity> groups,
    ValueNotifier<String>? search}) async {
  final container = ProviderContainer(overrides: [
    sessionControllerProvider.overrideWith(_FakeSession.new),
    profilesProvider.overrideWith((ref) => Stream.value(profiles)),
    groupsProvider.overrideWith((ref) => Stream.value(groups)),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: EizhuTheme.light(),
        home: ServersView(search: search ?? ValueNotifier<String>('')),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {  testWidgets('首页：未分组服务器直接显示，分组进卡片', (tester) async {
    await _pump(
      tester,
      profiles: [
        _profile('p1', 'loose'), // 未分组
        _profile('p2', 'inbox-1', groupId: 'g1'),
        _profile('p3', 'nested-1', groupId: 'g2'), // 子分组内，不出现在首页
      ],
      groups: [
        _group('g1', '生产'),
        _group('g2', '子组', parentId: 'g1'),
      ],
    );

    // 分组区 + 组卡与计数。
    expect(find.text('分组'), findsOneWidget);
    expect(find.text('生产'), findsOneWidget);
    expect(find.text('1 台服务器'), findsOneWidget,
        reason: 'hostCount 应统计组内服务器');

    // 服务器区只显示未分组。
    expect(find.text('服务器'), findsOneWidget);
    expect(find.text('loose'), findsOneWidget);
    expect(find.text('inbox-1'), findsNothing);
    expect(find.text('nested-1'), findsNothing);
    // 「全部」筛选已删除。
    expect(find.text('全部'), findsNothing);
  });

  testWidgets('分组详情：显示组内服务器与子分组', (tester) async {
    final container = await _pump(
      tester,
      profiles: [
        _profile('p2', 'inbox-1', groupId: 'g1'),
        _profile('p3', 'nested-1', groupId: 'g2'),
      ],
      groups: [
        _group('g1', '生产'),
        _group('g2', '子组', parentId: 'g1'),
      ],
    );

    await tester.tap(find.text('生产'));
    await tester.pumpAndSettle();

    expect(find.byType(GroupDetailPage), findsOneWidget);
    expect(find.text('inbox-1'), findsOneWidget);
    expect(find.text('子组'), findsOneWidget);
    expect(find.byType(GroupDetailPage), findsOneWidget);
    container.read; // container 仅为持有生命周期。
  });

  testWidgets('空组显示无服务器占位', (tester) async {
    await _pump(
      tester,
      profiles: const [],
      groups: [_group('g1', '空组')],
    );

    expect(find.text('空组'), findsOneWidget);
    expect(find.text('无服务器'), findsOneWidget);
  });

  testWidgets('搜索跨分组平铺全部匹配', (tester) async {
    final search = ValueNotifier<String>('ubuntu');
    await _pump(
      tester,
      profiles: [
        _profile('p1', 'loose', host: 'ubuntu-vm'),
        _profile('p2', 'inbox-1', groupId: 'g1'),
        _profile('p3', 'web-ubuntu', groupId: 'g1'),
      ],
      groups: [_group('g1', '生产')],
      search: search,
    );

    // 命中名称/主机，分组内也出现（平铺）。
    expect(find.text('loose'), findsOneWidget);
    expect(find.text('web-ubuntu'), findsOneWidget);
    expect(find.text('inbox-1'), findsNothing);
    expect(find.text('生产'), findsNothing); // 搜索时不显示分组区。

    search.value = '';
    await tester.pumpAndSettle();
    expect(find.text('inbox-1'), findsNothing); // 无搜索恢复分区布局。
    expect(find.text('生产'), findsOneWidget);
  });
}

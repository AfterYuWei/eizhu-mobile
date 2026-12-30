import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/providers.dart';
import '../../core/models/entities.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';
import '../credentials/vaults_view.dart';
import '../files/sftp_page.dart';
import '../servers/group_sheet.dart';
import '../servers/profile_edit_page.dart';
import '../servers/quick_connect_sheet.dart';
import '../servers/server_icons.dart';
import '../servers/ssh_config_import.dart';
import '../settings/settings_view.dart';
import '../terminal/session_registry.dart';
import '../terminal/terminal_page.dart';

bool usesTabletWorkspace(BoxConstraints size) =>
    size.maxWidth >= 720 && size.maxHeight >= 560;

class TabletWorkspace extends ConsumerStatefulWidget {
  const TabletWorkspace({super.key, this.terminalId, this.filesId});

  final String? terminalId;
  final String? filesId;

  @override
  ConsumerState<TabletWorkspace> createState() => _TabletWorkspaceState();
}

class _TabletWorkspaceState extends ConsumerState<TabletWorkspace> {
  String _query = '';

  void _terminal(String id) =>
      context.go('/terminal/${Uri.encodeComponent(id)}');

  void _files(String id) => context.go('/files/${Uri.encodeComponent(id)}');

  void _panel(String title, Widget page) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: page,
      ),
    ),
  );

  void _edit(ProfileEntity profile, List<GroupEntity> groups) =>
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProfileEditPage(profile: profile, groups: groups),
        ),
      );

  void _close(String id, List<ActiveSession> sessions) {
    final registry = ref.read(sessionRegistryProvider.notifier);
    if (id == widget.terminalId) {
      final next = sessions
          .where((session) => session.profileId != id)
          .firstOrNull;
      if (next == null) {
        context.go('/');
      } else {
        _terminal(next.profileId);
      }
    }
    unawaited(registry.close(id));
  }

  @override
  Widget build(BuildContext context) {
    final profiles =
        ref.watch(profilesProvider).asData?.value ?? const <ProfileEntity>[];
    final groups =
        ref.watch(groupsProvider).asData?.value ?? const <GroupEntity>[];
    final sessions = ref.watch(sessionRegistryProvider);
    final phase = ref.watch(syncProgressProvider).asData?.value.phase;
    final palette = EizhuPalette.of(context);
    final terminalId = widget.terminalId;
    final filesId = widget.filesId;
    final selected = terminalId ?? filesId;
    final active = sessions
        .where((item) => item.profileId == terminalId)
        .firstOrNull;
    final matches = profiles
        .where(
          (profile) =>
              _query.isEmpty ||
              profile.name.toLowerCase().contains(_query) ||
              profile.host.toLowerCase().contains(_query) ||
              profile.username.toLowerCase().contains(_query),
        )
        .toList();

    Widget server(ProfileEntity profile) => ListTile(
      minTileHeight: 58,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
      selectedColor: palette.fg,
      selected: selected == profile.id,
      selectedTileColor: palette.active,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EizhuTokens.radiusMd),
      ),
      leading: serverIcon(
        profile.icon ??
            groups
                .where((group) => group.id == profile.groupId)
                .firstOrNull
                ?.icon,
        size: 17,
        color: palette.fg3,
      ),
      title: Text(
        profile.name.isEmpty ? profile.host : profile.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        profile.host,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: () => _terminal(profile.id),
      trailing: PopupMenuButton<String>(
        tooltip: '服务器操作',
        onSelected: (action) =>
            action == 'files' ? _files(profile.id) : _edit(profile, groups),
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'files', child: Text('浏览文件')),
          PopupMenuItem(value: 'edit', child: Text('编辑服务器')),
        ],
      ),
    );

    List<Widget> groupContents(String? parent) => [
      for (final group in groups.where(
        (g) => (g.parentId?.isEmpty ?? true ? null : g.parentId) == parent,
      ))
        ExpansionTile(
          key: PageStorageKey(group.id),
          shape: const Border(),
          collapsedShape: const Border(),
          leading: const Icon(LucideIcons.folder, size: 17),
          title: Text(group.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          childrenPadding: const EdgeInsets.only(left: 12),
          children: groupContents(group.id),
        ),
      for (final profile in profiles.where(
        (item) =>
            (item.groupId == null ||
                    !groups.any((group) => group.id == item.groupId)
                ? null
                : item.groupId) ==
            parent,
      ))
        server(profile),
    ];

    return Scaffold(
      backgroundColor: palette.surfaceApp,
      body: SafeArea(
        child: Row(
          children: [
            Container(
              width: 258,
              margin: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Material(
                color: palette.panel,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 5),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '服务器',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: '快速连接',
                            icon: const Icon(LucideIcons.zap, size: 17),
                            onPressed: () => showQuickConnectSheet(context),
                          ),
                          const SizedBox(width: 4),
                          PopupMenuButton<String>(
                            tooltip: '更多操作',
                            onSelected: (value) {
                              if (value == 'group') {
                                showGroupEditSheet(context);
                              } else if (value == 'import') {
                                showSshConfigImportSheet(context);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'group',
                                child: Text('新建分组'),
                              ),
                              PopupMenuItem(
                                value: 'import',
                                child: Text('导入 SSH Config'),
                              ),
                            ],
                            icon: const Icon(LucideIcons.ellipsis, size: 18),
                          ),
                          IconButton.filledTonal(
                            tooltip: '新服务器',
                            icon: const Icon(LucideIcons.plus),
                            onPressed: () => _edit(emptyProfile, groups),
                          ),
                        ],
                      ),
                      TextField(
                        onTapOutside: (_) => FocusScope.of(context).unfocus(),
                        textInputAction: TextInputAction.search,
                        onChanged: (text) =>
                            setState(() => _query = text.trim().toLowerCase()),
                        decoration: const InputDecoration(
                          hintText: '搜索服务器',
                          prefixIcon: Icon(LucideIcons.search, size: 17),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: ListView(
                          children: _query.isEmpty
                              ? groupContents(null)
                              : matches.map(server).toList(),
                        ),
                      ),
                      Row(
                        children: [
                          for (final (label, icon, onTap)
                              in <(String, IconData, VoidCallback)>[
                                (
                                  '片段',
                                  LucideIcons.code,
                                  () => context.push('/snippets'),
                                ),
                                (
                                  '凭据',
                                  LucideIcons.keyRound,
                                  () => _panel('凭据', const VaultsView()),
                                ),
                                (
                                  '设置',
                                  LucideIcons.settings,
                                  () => _panel('设置', const SettingsView()),
                                ),
                              ])
                            Expanded(
                              child: TextButton(
                                onPressed: onTap,
                                style: TextButton.styleFrom(
                                  foregroundColor: palette.fg3,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(icon, size: 19),
                                    const SizedBox(height: 4),
                                    Text(
                                      label,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 10, 12, 10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: ColoredBox(
                    color: palette.panel,
                    child: Column(
                      children: [
                        if (sessions.isNotEmpty || terminalId != null)
                          SizedBox(
                            height: 56,
                            child: Row(
                              children: [
                                Expanded(
                                  child: ListView(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    scrollDirection: Axis.horizontal,
                                    children: [
                                      for (final session in sessions.reversed)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            right: 4,
                                          ),
                                          child: _TerminalTab(
                                            session: session,
                                            name:
                                                profiles
                                                    .where(
                                                      (profile) =>
                                                          profile.id ==
                                                          session.profileId,
                                                    )
                                                    .firstOrNull
                                                    ?.name ??
                                                '终端',
                                            selected:
                                                terminalId == session.profileId,
                                            onTap: () =>
                                                _terminal(session.profileId),
                                            onClose: () => _close(
                                              session.profileId,
                                              sessions,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (terminalId != null) ...[
                                  IconButton(
                                    tooltip: '浏览文件',
                                    icon: const Icon(
                                      LucideIcons.folder,
                                      size: 18,
                                    ),
                                    onPressed: () => _files(terminalId),
                                  ),
                                  IconButton(
                                    tooltip: '重新连接',
                                    icon: const Icon(
                                      LucideIcons.rotateCcw,
                                      size: 18,
                                    ),
                                    onPressed:
                                        active == null ||
                                            active.status ==
                                                SshSessionStatus.connecting
                                        ? null
                                        : () => ref
                                              .read(
                                                sessionRegistryProvider
                                                    .notifier,
                                              )
                                              .reconnect(terminalId),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        Expanded(
                          child: terminalId != null
                              ? TerminalPage(
                                  key: ValueKey(terminalId),
                                  profileId: terminalId,
                                  embedded: true,
                                )
                              : filesId != null
                              ? SftpPage(
                                  key: ValueKey(filesId),
                                  profileId: filesId,
                                  embedded: true,
                                )
                              : EzEmptyState(
                                  icon: LucideIcons.terminal,
                                  title:
                                      phase == SyncPhase.initial &&
                                          profiles.isEmpty
                                      ? '正在同步服务器'
                                      : '选择服务器',
                                  message: profiles.isEmpty
                                      ? null
                                      : '点按侧栏中的服务器打开终端。',
                                  action:
                                      profiles.isEmpty &&
                                          phase != SyncPhase.initial
                                      ? FilledButton.icon(
                                          onPressed: () =>
                                              _edit(emptyProfile, groups),
                                          icon: const Icon(
                                            LucideIcons.plus,
                                            size: 18,
                                          ),
                                          label: const Text('新服务器'),
                                        )
                                      : null,
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TerminalTab extends StatelessWidget {
  const _TerminalTab({
    required this.session,
    required this.name,
    required this.selected,
    required this.onTap,
    required this.onClose,
  });

  final ActiveSession session;
  final String name;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final palette = EizhuPalette.of(context);
    final ext = EizhuExt.of(context);
    final status = switch (session.status) {
      SshSessionStatus.connected => ('已连接', ext.green),
      SshSessionStatus.connecting => ('连接中', palette.fg4),
      SshSessionStatus.failed => ('连接失败', ext.red),
      SshSessionStatus.closed => ('已断开', palette.fg4),
    };

    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? palette.active : Colors.transparent,
        borderRadius: BorderRadius.circular(EizhuTokens.radiusMd),
        child: Row(
          children: [
            TextButton.icon(
              onPressed: onTap,
              icon: Tooltip(
                message: status.$1,
                child: Icon(Icons.circle, size: 7, color: status.$2),
              ),
              label: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 125),
                child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            IconButton(
              tooltip: '关闭 $name',
              onPressed: onClose,
              icon: const Icon(LucideIcons.x, size: 15),
            ),
          ],
        ),
      ),
    );
  }
}

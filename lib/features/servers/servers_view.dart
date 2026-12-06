import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/providers.dart';
import '../../app/session.dart';
import '../../core/models/entities.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';
import 'profile_edit_page.dart';
import 'server_card.dart';

/// 搜索跨分组匹配，默认显示分组和未分组服务器。
class ServersView extends ConsumerStatefulWidget {
  const ServersView({super.key, required this.search, this.bottomInset = 0});

  final ValueListenable<String> search;
  final double bottomInset;

  @override
  ConsumerState<ServersView> createState() => _ServersViewState();
}

class _ServersViewState extends ConsumerState<ServersView> {
  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionControllerProvider);
    if (!session.authenticated) {
      return const Center(child: CircularProgressIndicator());
    }
    final profileData = ref.watch(profilesProvider);
    final groupData = ref.watch(groupsProvider);
    final profiles = profileData.value ?? const <ProfileEntity>[];
    final groups = groupData.value ?? const <GroupEntity>[];
    final phase = profiles.isEmpty
        ? ref.watch(syncProgressProvider).value?.phase
        : null;
    if ((profileData.isLoading && profileData.value == null) ||
        (groupData.isLoading && groupData.value == null)) {
      return const Center(child: CircularProgressIndicator());
    }

    return ValueListenableBuilder<String>(
      valueListenable: widget.search,
      builder: (context, query, _) {
        final searching = query.trim().isNotEmpty;
        final q = query.toLowerCase();
        void addServer() => _openEditor(context, groups);

        // 未分组服务器直接显示在首页；有分组的点进分组卡再选。
        final ungrouped = profiles
            .where((p) => p.groupId == null || p.groupId!.isEmpty)
            .toList();
        final rootGroups = groups
            .where((g) => g.parentId == null || g.parentId!.isEmpty)
            .toList();
        final empty = rootGroups.isEmpty && ungrouped.isEmpty;

        Widget body;
        if (searching) {
          // 搜索跨分组平铺全部匹配。
          final matches = profiles.where((p) {
            return p.name.toLowerCase().contains(q) ||
                p.host.toLowerCase().contains(q) ||
                p.username.toLowerCase().contains(q);
          }).toList();
          body = matches.isEmpty
              ? const EzEmptyState(
                  icon: LucideIcons.search,
                  title: '无匹配服务器',
                  message: '换个关键词试试',
                )
              : ListView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    EizhuTokens.spaceSm,
                    20,
                    EizhuTokens.spaceLg + widget.bottomInset,
                  ),
                  children: [
                    for (final profile in matches)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: EizhuTokens.spaceSm,
                        ),
                        child: ServerCard(profile: profile, groups: groups),
                      ),
                  ],
                );
        } else if (empty) {
          body = phase == SyncPhase.initial
              ? const EzEmptyState(
                  icon: LucideIcons.refreshCw,
                  title: '正在同步服务器',
                )
              : EzEmptyState(
                  icon: LucideIcons.server,
                  title: '暂无服务器',
                  message: '添加第一台主机，开始使用 SSH。',
                  action: FilledButton.icon(
                    onPressed: addServer,
                    icon: const Icon(LucideIcons.plus, size: 18),
                    label: const Text('新服务器'),
                  ),
                );
        } else {
          body = ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              EizhuTokens.spaceSm,
              20,
              80 + widget.bottomInset,
            ),
            children: [
              if (rootGroups.isNotEmpty) ...[
                const EzSectionHeader('分组'),
                for (final group in rootGroups)
                  Padding(
                    padding: const EdgeInsets.only(bottom: EizhuTokens.spaceSm),
                    child: GroupCard(
                      group: group,
                      hostCount: profiles
                          .where((p) => p.groupId == group.id)
                          .length,
                    ),
                  ),
                const SizedBox(height: EizhuTokens.spaceMd),
              ],
              if (ungrouped.isNotEmpty) ...[
                const EzSectionHeader('服务器'),
                for (final profile in ungrouped)
                  Padding(
                    padding: const EdgeInsets.only(bottom: EizhuTokens.spaceSm),
                    child: ServerCard(profile: profile, groups: groups),
                  ),
              ],
            ],
          );
        }

        return Scaffold(
          floatingActionButton:
              empty || searching || MediaQuery.viewInsetsOf(context).bottom > 0
              ? null
              : Padding(
                  padding: EdgeInsets.only(bottom: widget.bottomInset),
                  child: FloatingActionButton.extended(
                    heroTag: 'fab-servers',
                    onPressed: addServer,
                    icon: const Icon(LucideIcons.plus),
                    label: const Text('新服务器'),
                  ),
                ),
          body: body,
        );
      },
    );
  }

  void _openEditor(BuildContext context, List<GroupEntity> groups) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileEditPage(profile: emptyProfile, groups: groups),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';
import 'group_sheet.dart';
import 'profile_edit_page.dart';
import 'server_card.dart';

/// 分组详情页：组内服务器列表（可含子分组），支持重命名、新建子分组与删除分组。
class GroupDetailPage extends ConsumerWidget {
  const GroupDetailPage({super.key, required this.group});

  final GroupEntity group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles =
        ref.watch(profilesProvider).asData?.value ?? const <ProfileEntity>[];
    final groups =
        ref.watch(groupsProvider).asData?.value ?? const <GroupEntity>[];
    final current = groups.where((g) => g.id == group.id).firstOrNull ?? group;

    final members = profiles.where((p) => p.groupId == current.id).toList();
    final childGroups = groups.where((g) => g.parentId == current.id).toList();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(current.name),
        actions: [
          IconButton(
            tooltip: '新建子分组',
            icon: const Icon(LucideIcons.folderPlus, size: 19),
            onPressed: () => showGroupEditSheet(context, parentId: current.id),
          ),
          PopupMenuButton<String>(
            tooltip: '分组设置',
            icon: const Icon(LucideIcons.ellipsis, size: 19),
            onSelected: (value) async {
              if (value == 'rename') {
                await showGroupEditSheet(context, existing: current);
              } else if (value == 'delete') {
                final deleted = await confirmDeleteGroup(context, ref, current);
                if (deleted && context.mounted) {
                  Navigator.of(context).pop();
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'rename', child: Text('重命名分组')),
              PopupMenuItem(value: 'delete', child: Text('删除分组')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-group-detail',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProfileEditPage(
              profile: emptyProfile,
              groups: groups,
              initialGroupId: current.id,
            ),
          ),
        ),
        label: const Text('新服务器'),
        icon: const Icon(LucideIcons.plus),
      ),
      body: Builder(
        builder: (context) => members.isEmpty && childGroups.isEmpty
            ? Padding(
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top,
                ),
                child: const EzEmptyState(
                  icon: LucideIcons.folder,
                  title: '分组内暂无服务器',
                  message: '点击右下角“新服务器”添加，或点右上角创建子分组',
                ),
              )
            : EzEdgeFade(
                child: ListView(
                  padding: ezFadeScrollPadding(context, bottom: 88),
                  children: [
                    if (childGroups.isNotEmpty) ...[
                      const EzSectionHeader('子分组'),
                      for (final child in childGroups)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: EizhuTokens.spaceSm,
                          ),
                          child: GroupCard(
                            group: child,
                            hostCount: profiles
                                .where((p) => p.groupId == child.id)
                                .length,
                          ),
                        ),
                      const SizedBox(height: EizhuTokens.spaceMd),
                    ],
                    if (members.isNotEmpty) ...[
                      const EzSectionHeader('服务器'),
                      for (final profile in members)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: EizhuTokens.spaceSm,
                          ),
                          child: ServerCard(profile: profile, groups: groups),
                        ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

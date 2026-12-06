import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';
import 'profile_edit_page.dart';
import 'server_card.dart';

/// 分组详情页：组内服务器列表（可含子分组），点服务器直接进终端。
class GroupDetailPage extends ConsumerWidget {
  const GroupDetailPage({super.key, required this.group});

  final GroupEntity group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles =
        ref.watch(profilesProvider).asData?.value ?? const <ProfileEntity>[];
    final groups =
        ref.watch(groupsProvider).asData?.value ?? const <GroupEntity>[];

    final members = profiles.where((p) => p.groupId == group.id).toList();
    final childGroups = groups.where((g) => g.parentId == group.id).toList();

    return Scaffold(
      appBar: AppBar(title: Text(group.name)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-group-detail',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProfileEditPage(
              profile: emptyProfile,
              groups: groups,
              initialGroupId: group.id,
            ),
          ),
        ),
        label: const Text('新服务器'),
        icon: const Icon(LucideIcons.plus),
      ),
      body: members.isEmpty && childGroups.isEmpty
          ? EzEmptyState(
              icon: LucideIcons.folder,
              title: '分组内暂无服务器',
              message: '点击右下角“新服务器”添加，或在服务器编辑页选择本分组',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                EizhuTokens.spaceMd,
                EizhuTokens.spaceSm,
                EizhuTokens.spaceMd,
                88,
              ),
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
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/session.dart';
import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';
import 'profile_edit_page.dart';
import 'server_card.dart';

/// 服务器标签页：分组卡 + 未分组服务器卡（Termius 式两段布局）。
/// 搜索时平铺列出全部匹配（含分组内）。搜索入口在主页标题栏。
class ServersView extends ConsumerStatefulWidget {
  const ServersView({super.key, required this.search});

  /// 主页标题栏搜索词（Termius 式：点放大镜出现输入框）。
  final ValueListenable<String> search;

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
    final profiles =
        ref.watch(profilesProvider).value ?? const <ProfileEntity>[];
    final groups = ref.watch(groupsProvider).value ?? const <GroupEntity>[];

    return ValueListenableBuilder<String>(
      valueListenable: widget.search,
      builder: (context, query, _) {
        final searching = query.trim().isNotEmpty;
        final q = query.toLowerCase();

        // 未分组服务器直接显示在首页；有分组的点进分组卡再选。
        final ungrouped = profiles
            .where((p) => p.groupId == null || p.groupId!.isEmpty)
            .toList();
        final rootGroups = groups
            .where((g) => g.parentId == null || g.parentId!.isEmpty)
            .toList();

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
                  padding: const EdgeInsets.fromLTRB(
                    EizhuTokens.spaceMd,
                    EizhuTokens.spaceSm,
                    EizhuTokens.spaceMd,
                    88,
                  ),
                  children: [
                    for (final profile in matches)
                      Padding(
                        padding:
                            const EdgeInsets.only(bottom: EizhuTokens.spaceSm),
                        child: ServerCard(profile: profile, groups: groups),
                      ),
                  ],
                );
        } else if (rootGroups.isEmpty && ungrouped.isEmpty) {
          body = EzEmptyState(
            icon: LucideIcons.server,
            title: '暂无服务器',
            message: '点击右下角“新服务器”添加第一台主机',
          );
        } else {
          body = ListView(
            padding: const EdgeInsets.fromLTRB(
              EizhuTokens.spaceMd,
              EizhuTokens.spaceSm,
              EizhuTokens.spaceMd,
              88,
            ),
            children: [
              if (rootGroups.isNotEmpty) ...[
                const EzSectionHeader('分组'),
                for (final group in rootGroups)
                  Padding(
                    padding: const EdgeInsets.only(bottom: EizhuTokens.spaceSm),
                    child: GroupCard(
                      group: group,
                      hostCount:
                          profiles.where((p) => p.groupId == group.id).length,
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
          floatingActionButtonLocation: const EzDockFabLocation(),
          floatingActionButton: FloatingActionButton(
            // heroTag 必填唯一：home 的 PageView 经 KeepAlive 同时挂载多个
            // 带 FAB 的页面，默认 tag 同 subtree 撞车（Hero 冲突异常）。
            heroTag: 'fab-servers',
            onPressed: () => _openEditor(context, null, groups),
            tooltip: '新服务器',
            child: const Icon(LucideIcons.plus),
          ),
          body: body,
        );
      },
    );
  }

  void _openEditor(
    BuildContext context,
    ProfileEntity? profile,
    List<GroupEntity> groups,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ProfileEditPage(profile: profile ?? emptyProfile, groups: groups),
      ),
    );
  }
}

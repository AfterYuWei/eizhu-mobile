import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/mutations.dart';
import 'profile_edit_page.dart';
import 'group_detail_page.dart';
import 'server_icons.dart';

/// 分组卡（首页/分组页共用）：图标瓦片 + 组名 + 组内服务器数，
/// 点进分组详情页。
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.group, required this.hostCount});

  final GroupEntity group;
  final int hostCount;

  @override
  Widget build(BuildContext context) {
    final pal = EizhuPalette.of(context);
    return EzPanel(
      padding: EdgeInsets.zero,
      radius: EizhuTokens.radiusXl,
      child: EzListRow(
        large: true,
        leading: SizedBox(
          width: 44,
          height: 44,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: pal.elevated,
              borderRadius: BorderRadius.circular(EizhuTokens.radiusLg),
            ),
            // 分组固定用文件夹图标（容器语义），不与服务器品牌图标混用；
            // 服务器卡没设图标时才回落分组图标，二者不会同款。
            child: Icon(LucideIcons.folder, size: 20, color: pal.fg3),
          ),
        ),
        title: group.name,
        subtitle: hostCount == 0 ? '无服务器' : '$hostCount 台服务器',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => GroupDetailPage(group: group)),
        ),
        borderRadius: const BorderRadius.all(
          Radius.circular(EizhuTokens.radiusXl),
        ),
      ),
    );
  }
}

/// 服务器大卡（首页/分组页共用）：图标瓦片 + 名称 + ssh 连接摘要，
/// 点击进终端，长按弹操作菜单（连接 / 编辑 / 删除）。
class ServerCard extends ConsumerWidget {
  const ServerCard({super.key, required this.profile, required this.groups});

  final ProfileEntity profile;
  final List<GroupEntity> groups;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = EizhuPalette.of(context);
    final group = groups.where((g) => g.id == profile.groupId).firstOrNull;
    return EzPanel(
      padding: EdgeInsets.zero,
      radius: EizhuTokens.radiusXl,
      child: EzListRow(
        large: true,
        showChevron: false,
        leading: SizedBox(
          width: 44,
          height: 44,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: pal.elevated,
              borderRadius: BorderRadius.circular(EizhuTokens.radiusLg),
            ),
            child: Center(
              child: serverIcon(
                profile.icon ?? group?.icon,
                size: 20,
                color: pal.fg3,
              ),
            ),
          ),
        ),
        title: profile.name.isEmpty ? profile.host : profile.name,
        subtitle:
            'ssh ${profile.username}@${profile.host}${profile.port == 22 ? '' : ':${profile.port}'}',
        subtitleMono: true,
        onTap: () => context.go('/terminal/${profile.id}'),
        onLongPress: () => _openActions(context, ref),
        trailing: IconButton(
          tooltip: '服务器操作',
          icon: const Icon(LucideIcons.ellipsis, size: 20),
          onPressed: () => _openActions(context, ref),
        ),
        borderRadius: const BorderRadius.all(
          Radius.circular(EizhuTokens.radiusXl),
        ),
      ),
    );
  }

  /// 长按服务器卡：操作菜单（连接 / 编辑 / 删除）。
  void _openActions(BuildContext context, WidgetRef ref) {
    ezShowSheet<void>(
      context: context,
      title: profile.name,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(
          EizhuTokens.spaceLg,
          EizhuTokens.spaceXs,
          EizhuTokens.spaceLg,
          EizhuTokens.spaceLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetAction(
              sheetContext,
              icon: LucideIcons.terminal,
              label: '连接',
              onTap: () {
                Navigator.pop(sheetContext);
                context.go('/terminal/${profile.id}');
              },
            ),
            _sheetAction(
              sheetContext,
              icon: LucideIcons.folderOpen,
              label: '浏览文件',
              onTap: () {
                Navigator.pop(sheetContext);
                context.push('/files/${Uri.encodeComponent(profile.id)}');
              },
            ),
            _sheetAction(
              sheetContext,
              icon: LucideIcons.squarePen,
              label: '编辑',
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        ProfileEditPage(profile: profile, groups: groups),
                  ),
                );
              },
            ),
            _sheetAction(
              sheetContext,
              icon: LucideIcons.trash2,
              label: '删除',
              danger: true,
              onTap: () async {
                Navigator.pop(sheetContext);
                final confirmed = await ezConfirmDialog(
                  context,
                  title: '删除服务器',
                  message: '确定删除「${profile.name}」？',
                  confirmLabel: '删除',
                  danger: true,
                );
                if (confirmed && context.mounted) {
                  await ItemMutations.deleteProfile(ref, profile);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheetAction(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    final ext = EizhuExt.of(context);
    final color = danger ? ext.red : EizhuPalette.of(context).fg;
    return InkWell(
      borderRadius: BorderRadius.circular(EizhuTokens.radiusMd),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: EizhuTokens.spaceSm,
          vertical: 14,
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: EizhuTokens.spaceMd),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

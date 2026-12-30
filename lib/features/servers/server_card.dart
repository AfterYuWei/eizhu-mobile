import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/mutations.dart';
import '../terminal/session_registry.dart';
import 'group_detail_page.dart';
import 'group_sheet.dart';
import 'profile_edit_page.dart';
import 'server_icons.dart';

/// 分组卡（首页/分组页共用）：图标瓦片 + 组名 + 组内服务器数，
/// 点进分组详情页，长按或点菜单支持重命名、新建子分组、删除。
class GroupCard extends ConsumerWidget {
  const GroupCard({super.key, required this.group, required this.hostCount});

  final GroupEntity group;
  final int hostCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = EizhuPalette.of(context);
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
            // 分组固定用文件夹图标（容器语义），不与服务器品牌图标混用；
            // 服务器卡没设图标时才回落分组图标，二者不会同款。
            child: Icon(LucideIcons.folder, size: 20, color: pal.fg3),
          ),
        ),
        title: group.name,
        subtitle: hostCount == 0 ? '无服务器' : '$hostCount 台服务器',
        trailing: IconButton(
          tooltip: '分组操作',
          icon: const Icon(LucideIcons.ellipsis, size: 20),
          onPressed: () => _openActions(context, ref),
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => GroupDetailPage(group: group)),
        ),
        onLongPress: () => _openActions(context, ref),
        borderRadius: const BorderRadius.all(
          Radius.circular(EizhuTokens.radiusXl),
        ),
      ),
    );
  }

  void _openActions(BuildContext context, WidgetRef ref) {
    ezShowSheet<void>(
      context: context,
      title: group.name,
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
            EzSheetAction(
              icon: LucideIcons.folderOpen,
              label: '打开分组',
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => GroupDetailPage(group: group),
                  ),
                );
              },
            ),
            EzSheetAction(
              icon: LucideIcons.squarePen,
              label: '重命名分组',
              onTap: () {
                Navigator.pop(sheetContext);
                showGroupEditSheet(context, existing: group);
              },
            ),
            EzSheetAction(
              icon: LucideIcons.folderPlus,
              label: '新建子分组',
              onTap: () {
                Navigator.pop(sheetContext);
                showGroupEditSheet(context, parentId: group.id);
              },
            ),
            EzSheetAction(
              icon: LucideIcons.trash2,
              label: '删除分组',
              danger: true,
              onTap: () async {
                Navigator.pop(sheetContext);
                await confirmDeleteGroup(context, ref, group);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// 服务器大卡（首页/分组页共用）：图标瓦片 + 活跃会话状态点 + 名称 + ssh 连接摘要，
/// 点击进终端，长按或点菜单弹操作列表（连接 / 文件 / 复制命令 / 编辑 / 删除）。
class ServerCard extends ConsumerWidget {
  const ServerCard({super.key, required this.profile, required this.groups});

  final ProfileEntity profile;
  final List<GroupEntity> groups;

  String get _sshCommand {
    final user = profile.username.isEmpty ? 'root' : profile.username;
    final portFlag = profile.port == 22 ? '' : ' -p ${profile.port}';
    return 'ssh$portFlag $user@${profile.host}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = EizhuPalette.of(context);
    final ext = EizhuExt.of(context);
    final group = groups.where((g) => g.id == profile.groupId).firstOrNull;
    final sessionStatus = ref.watch(
      sessionRegistryProvider.select(
        (list) =>
            list.where((s) => s.profileId == profile.id).firstOrNull?.status,
      ),
    );
    final dotColor = switch (sessionStatus) {
      SshSessionStatus.connected => ext.green,
      SshSessionStatus.connecting => pal.accent,
      _ => null,
    };

    return EzPanel(
      padding: EdgeInsets.zero,
      radius: EizhuTokens.radiusXl,
      child: EzListRow(
        large: true,
        showChevron: false,
        leading: Stack(
          clipBehavior: Clip.none,
          children: [
            SizedBox(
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
            if (dotColor != null)
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: pal.panel, width: 2),
                  ),
                ),
              ),
          ],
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

  /// 长按或点击菜单按钮：操作菜单（连接 / 浏览文件 / 复制连接命令 / 编辑 / 删除）。
  void _openActions(BuildContext context, WidgetRef ref) {
    final title = profile.name.isEmpty ? profile.host : profile.name;
    ezShowSheet<void>(
      context: context,
      title: title,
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
            EzSheetAction(
              icon: LucideIcons.terminal,
              label: '连接终端',
              onTap: () {
                Navigator.pop(sheetContext);
                context.go('/terminal/${profile.id}');
              },
            ),
            EzSheetAction(
              icon: LucideIcons.folderOpen,
              label: '浏览文件',
              onTap: () {
                Navigator.pop(sheetContext);
                context.push('/files/${Uri.encodeComponent(profile.id)}');
              },
            ),
            EzSheetAction(
              icon: LucideIcons.copy,
              label: '复制连接命令',
              subtitle: _sshCommand,
              onTap: () async {
                Navigator.pop(sheetContext);
                await Clipboard.setData(ClipboardData(text: _sshCommand));
                HapticFeedback.lightImpact();
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('已复制 SSH 连接命令')));
                }
              },
            ),
            EzSheetAction(
              icon: LucideIcons.squarePen,
              label: '编辑服务器',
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
            EzSheetAction(
              icon: LucideIcons.trash2,
              label: '删除服务器',
              danger: true,
              onTap: () async {
                Navigator.pop(sheetContext);
                final confirmed = await ezConfirmDialog(
                  context,
                  title: '删除服务器',
                  message: '确定删除「$title」？',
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
}

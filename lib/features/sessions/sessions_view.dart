import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../servers/server_icons.dart';
import '../terminal/session_registry.dart';

/// 会话标签页：记录全部 SSH 会话（连接中/已连接/失败/已断开），点按返回终端。
class SessionsView extends ConsumerWidget {
  const SessionsView({super.key, this.onBrowseServers, this.bottomInset = 0});

  final VoidCallback? onBrowseServers;
  final double bottomInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = EizhuPalette.of(context);
    final sessions = ref.watch(sessionRegistryProvider);
    final profiles =
        ref.watch(profilesProvider).asData?.value ?? const <ProfileEntity>[];
    return Scaffold(
      body: sessions.isEmpty
          ? EzEmptyState(
              icon: LucideIcons.terminal,
              title: '暂无会话',
              message: '打开服务器后，可以从这里继续使用终端。',
              action: onBrowseServers == null
                  ? null
                  : FilledButton(
                      onPressed: onBrowseServers,
                      child: const Text('前往服务器'),
                    ),
            )
          : ListView.separated(
              padding: EdgeInsets.fromLTRB(
                20,
                EizhuTokens.spaceXs,
                20,
                EizhuTokens.spaceLg + bottomInset,
              ),
              itemCount: sessions.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: EizhuTokens.spaceSm),
              itemBuilder: (context, index) {
                final session = sessions[index];
                final profile =
                    profiles
                        .where((x) => x.id == session.profileId)
                        .firstOrNull ??
                    session.ephemeralProfile;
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
                          borderRadius: BorderRadius.circular(
                            EizhuTokens.radiusLg,
                          ),
                        ),
                        child: Center(
                          child: serverIcon(
                            profile?.icon,
                            size: 20,
                            color: pal.fg3,
                          ),
                        ),
                      ),
                    ),
                    title: _displayName(profile, session.profileId),
                    subtitle: profile == null
                        ? null
                        : '${profile.username}@${profile.host}:${profile.port}',
                    subtitleMono: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _SessionStatusPill(session.status),
                        IconButton(
                          tooltip: '会话操作',
                          icon: const Icon(LucideIcons.ellipsis, size: 20),
                          onPressed: () =>
                              _openActions(context, ref, session, profile),
                        ),
                      ],
                    ),
                    showChevron: false,
                    onTap: () => context.go('/terminal/${session.profileId}'),
                    onLongPress: () =>
                        _openActions(context, ref, session, profile),
                    borderRadius: const BorderRadius.all(
                      Radius.circular(EizhuTokens.radiusXl),
                    ),
                  ),
                );
              },
            ),
    );
  }

  static String _displayName(ProfileEntity? profile, String fallback) {
    if (profile == null) return fallback;
    return profile.name.isEmpty ? profile.host : profile.name;
  }

  /// 长按或点击菜单按钮：操作菜单（返回 / 浏览文件 / 重连 / 断开并移除）。
  void _openActions(
    BuildContext context,
    WidgetRef ref,
    ActiveSession session,
    ProfileEntity? profile,
  ) {
    ezShowSheet<void>(
      context: context,
      title: _displayName(profile, session.profileId),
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
              label: '返回会话',
              onTap: () {
                Navigator.pop(sheetContext);
                context.go('/terminal/${session.profileId}');
              },
            ),
            if (profile != null)
              EzSheetAction(
                icon: LucideIcons.folderOpen,
                label: '浏览文件',
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.push('/files/${Uri.encodeComponent(profile.id)}');
                },
              ),
            EzSheetAction(
              icon: LucideIcons.rotateCcw,
              label: '重新连接',
              onTap: () {
                Navigator.pop(sheetContext);
                ref
                    .read(sessionRegistryProvider.notifier)
                    .reconnect(session.profileId);
              },
            ),
            EzSheetAction(
              icon: LucideIcons.unplug,
              label: '断开并移除',
              danger: true,
              onTap: () {
                Navigator.pop(sheetContext);
                ref
                    .read(sessionRegistryProvider.notifier)
                    .close(session.profileId);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionStatusPill extends StatelessWidget {
  final SshSessionStatus status;

  const _SessionStatusPill(this.status);

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final (label, color) = switch (status) {
      SshSessionStatus.connecting => ('连接中', p.accent),
      SshSessionStatus.connected => ('已连接', p.green),
      SshSessionStatus.failed => ('连接失败', p.red),
      SshSessionStatus.closed => ('已断开', p.fg4),
    };
    return EzStatusPill(label, color: color);
  }
}

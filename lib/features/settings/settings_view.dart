import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/providers.dart';
import '../../app/session.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../../core/models/entities.dart';

/// 设置标签页：账号、同步状态、冲突处理、退出登录。
/// 布局对齐桌面设置页：发丝边卡片分组 + 行式条目。
class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final pending = ref.watch(pendingCountProvider).value ?? 0;
    final conflicts = ref.watch(conflictCountProvider).value ?? 0;
    final p = EizhuPalette.of(context);
    final ext = EizhuExt.of(context);

    return ListView(
      padding: const EdgeInsets.all(EizhuTokens.spaceMd),
      children: [
        EzPanel(
          padding: EdgeInsets.zero,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: EizhuTokens.spaceMd, vertical: 6),
            leading: Container(
              width: EizhuTokens.iconBox,
              height: EizhuTokens.iconBox,
              decoration: BoxDecoration(
                color: p.active,
                borderRadius: BorderRadius.circular(EizhuTokens.radiusMd),
              ),
              alignment: Alignment.center,
              child: Icon(LucideIcons.userRound, size: 18, color: p.fg3),
            ),
            title: Text(session.email ?? '未登录',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: p.fg)),
            subtitle: session.userId == null
                ? null
                : Text('用户 ID ${session.userId}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: EizhuTheme.mono(context, size: 11.5, color: p.fg4)),
          ),
        ),
        const SizedBox(height: EizhuTokens.spaceSm),
        EzPanel(
          padding: EdgeInsets.zero,
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: EizhuTokens.spaceMd, vertical: 4),
            leading: Container(
              width: EizhuTokens.iconBox,
              height: EizhuTokens.iconBox,
              decoration: BoxDecoration(
                color: p.active,
                borderRadius: BorderRadius.circular(EizhuTokens.radiusMd),
              ),
              alignment: Alignment.center,
              child: Icon(LucideIcons.refreshCw, size: 17, color: p.fg3),
            ),
            title: Text('同步状态',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: p.fg)),
            subtitle: Text(pending == 0 ? '已同步' : '待上传 $pending 条',
                style: TextStyle(fontSize: 12.5, color: p.fg4)),
            trailing: EzStatusPill(
              pending == 0 ? '已同步' : '待上传',
              color: pending == 0 ? ext.green : ext.yellow,
            ),
          ),
        ),
        const SizedBox(height: EizhuTokens.spaceSm),
        EzPanel(
          padding: EdgeInsets.zero,
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: EizhuTokens.spaceMd, vertical: 4),
            leading: Container(
              width: EizhuTokens.iconBox,
              height: EizhuTokens.iconBox,
              decoration: BoxDecoration(
                color: conflicts > 0 ? ext.redBg : p.active,
                borderRadius: BorderRadius.circular(EizhuTokens.radiusMd),
              ),
              alignment: Alignment.center,
              child: Icon(
                conflicts > 0 ? LucideIcons.triangleAlert : LucideIcons.shieldCheck,
                size: 17,
                color: conflicts > 0 ? ext.red : p.fg3,
              ),
            ),
            title: Text('冲突',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: p.fg)),
            subtitle: Text(conflicts == 0 ? '没有待处理的冲突' : '$conflicts 条条目冲突需要处理',
                style: TextStyle(fontSize: 12.5, color: p.fg4)),
            trailing: conflicts > 0
                ? EzStatusPill('$conflicts', color: ext.red)
                : null,
            onTap: conflicts > 0 ? () => _showConflicts(context, ref) : null,
          ),
        ),
        const SizedBox(height: EizhuTokens.spaceSm),
        EzPanel(
          padding: EdgeInsets.zero,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: EizhuTokens.spaceMd, vertical: 4),
            leading: Container(
              width: EizhuTokens.iconBox,
              height: EizhuTokens.iconBox,
              decoration: BoxDecoration(
                color: ext.redBg,
                borderRadius: BorderRadius.circular(EizhuTokens.radiusMd),
              ),
              alignment: Alignment.center,
              child: Icon(LucideIcons.logOut, size: 17, color: ext.red),
            ),
            title: Text('退出登录',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: ext.red)),
            subtitle: Text('将清除本机所有同步数据与凭据',
                style: TextStyle(fontSize: 12.5, color: p.fg4)),
            onTap: () async {
              final confirmed = await ezConfirmDialog(
                context,
                title: '退出登录',
                message: '将清除本机所有同步数据与凭据，确定继续？',
                confirmLabel: '退出',
                danger: true,
              );
              if (confirmed && context.mounted) {
                await ref.read(sessionControllerProvider.notifier).logout();
              }
            },
          ),
        ),
        const SizedBox(height: EizhuTokens.spaceLg),
        Center(
          child: Text('Eizhu Mobile · master-v1 · sync v2',
              style: EizhuTheme.mono(context, size: 11, color: p.fg5)),
        ),
      ],
    );
  }

  void _showConflicts(BuildContext context, WidgetRef ref) {
    ezShowSheet<void>(
      context: context,
      title: '条目冲突',
      builder: (_) => const _ConflictsSheet(),
    );
  }
}

class _ConflictsSheet extends ConsumerStatefulWidget {
  const _ConflictsSheet();

  @override
  ConsumerState<_ConflictsSheet> createState() => _ConflictsSheetState();
}

class _ConflictsSheetState extends ConsumerState<_ConflictsSheet> {
  @override
  Widget build(BuildContext context) {
    final db = ref.watch(databaseProvider);
    final p = EizhuPalette.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(EizhuTokens.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('选择保留本地修改或采用云端版本。',
                style: TextStyle(fontSize: 13, color: p.fg4)),
            const SizedBox(height: EizhuTokens.spaceSm),
            Flexible(
              child: StreamBuilder(
                stream: db.select(db.syncConflictRows).watch(),
                builder: (context, snapshot) {
                  final rows = snapshot.data ?? const [];
                  if (rows.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(EizhuTokens.spaceMd),
                      child: Text('没有冲突', style: TextStyle(fontSize: 13, color: p.fg4)),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: rows.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: EizhuTokens.spaceSm),
                    itemBuilder: (context, index) {
                      final row = rows[index];
                      return EzPanel(
                        color: p.elevated,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${row.itemType} · ${row.itemId}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.fg)),
                            const SizedBox(height: 4),
                            Text('本地版本与云端版本（revision ${row.remoteRevision}）不一致',
                                style: TextStyle(fontSize: 12, color: p.fg4)),
                            const SizedBox(height: EizhuTokens.spaceXs),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () async {
                                    final engine = ref.read(syncEngineProvider);
                                    await engine.resolveUseCloud(
                                      ItemType.fromWire(row.itemType),
                                      row.itemId,
                                    );
                                    await engine.wake();
                                  },
                                  child: const Text('采用云端'),
                                ),
                                const SizedBox(width: EizhuTokens.spaceXs),
                                FilledButton(
                                  onPressed: () async {
                                    final engine = ref.read(syncEngineProvider);
                                    await engine.resolveKeepLocal(
                                      ItemType.fromWire(row.itemType),
                                      row.itemId,
                                    );
                                    await engine.wake();
                                  },
                                  child: const Text('保留本地'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

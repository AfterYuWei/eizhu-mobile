import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import 'settings_rows.dart';

/// 云同步二级页：同步始终在后台自动进行（SSE 推送 + 周期兜底 + 保存即上传），
/// 本页只呈现状态与冲突处理，不提供开关或手动同步入口。
class SyncPage extends ConsumerWidget {
  const SyncPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingCountProvider).value ?? 0;
    final conflicts = ref.watch(conflictCountProvider).value ?? 0;
    final p = EizhuPalette.of(context);
    final ext = EizhuExt.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('云同步')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(EizhuTokens.spaceMd),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: EizhuTokens.spaceXs,
                vertical: EizhuTokens.spaceXs,
              ),
              child: Text(
                '同步在后台自动进行：服务器变更实时推送，本地保存后立即上传，无需手动操作。',
                style: TextStyle(fontSize: 12.5, height: 1.5, color: p.fg4),
              ),
            ),
            const SizedBox(height: EizhuTokens.spaceSm),
            SettingsFieldRow(
              title: '同步状态',
              desc: pending == 0 ? '本机与云端条目一致' : '本机有 $pending 条修改待上传',
              trailing: EzStatusPill(
                pending == 0 ? '已同步' : '待上传',
                color: pending == 0 ? ext.green : ext.yellow,
              ),
            ),
            SettingsFieldRow(
              title: '冲突',
              desc: conflicts == 0 ? '没有待处理的冲突' : '$conflicts 条条目冲突需要处理',
              trailing:
                  conflicts > 0 ? EzStatusPill('$conflicts', color: ext.red) : null,
              onTap: conflicts > 0 ? () => _showConflicts(context) : null,
            ),
          ],
        ),
      ),
    );
  }

  void _showConflicts(BuildContext context) {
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

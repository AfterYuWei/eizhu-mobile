import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../core/models/entities.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import 'settings_rows.dart';

String syncStatusLabel(SyncPhase phase, int? pending, int conflicts) {
  if (conflicts > 0) return '冲突 $conflicts';
  return switch (phase) {
    SyncPhase.waiting => '等待同步',
    SyncPhase.initial => '首次同步中',
    SyncPhase.syncing => '同步中',
    SyncPhase.failed => '同步失败',
    SyncPhase.complete when pending == null => '确认状态中',
    SyncPhase.complete when pending == 0 => '已同步',
    SyncPhase.complete => '待上传 $pending',
  };
}

class SyncPage extends ConsumerWidget {
  const SyncPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingCountProvider).value;
    final conflicts = ref.watch(conflictCountProvider).value ?? 0;
    final progress =
        ref.watch(syncProgressProvider).value ??
        const SyncProgress(SyncPhase.waiting);
    final lastSuccess = progress.lastSuccess;
    final label = syncStatusLabel(progress.phase, pending, conflicts);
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
                '账号和端到端加密数据通过 Eizhu Admin 同步。',
                style: TextStyle(fontSize: 12.5, height: 1.5, color: p.fg4),
              ),
            ),
            const SizedBox(height: EizhuTokens.spaceSm),
            SettingsFieldRow(
              title: '同步状态',
              desc: pending != null && pending > 0
                  ? '有 $pending 条本地修改待上传'
                  : null,
              trailing: EzStatusPill(
                label,
                color: conflicts > 0 || progress.phase == SyncPhase.failed
                    ? ext.red
                    : (label == '已同步' ? ext.green : ext.yellow),
              ),
            ),
            SettingsFieldRow(
              title: '最近成功同步',
              desc: lastSuccess == null
                  ? '等待首次成功同步'
                  : DateFormat('yyyy-MM-dd HH:mm')
                        .format(lastSuccess.toLocal()),
              trailing: TextButton(
                onPressed:
                    progress.phase == SyncPhase.initial ||
                        progress.phase == SyncPhase.syncing
                    ? null
                    : () => ref.read(syncEngineProvider).wakeInBackground(),
                child: const Text('立即同步'),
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

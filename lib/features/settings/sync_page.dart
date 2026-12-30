import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/providers.dart';
import '../../app/session.dart';
import '../../core/models/entities.dart';
import '../../core/storage/item_repository.dart';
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

class SyncPage extends ConsumerStatefulWidget {
  const SyncPage({super.key});

  @override
  ConsumerState<SyncPage> createState() => _SyncPageState();
}

class _SyncPageState extends ConsumerState<SyncPage> {
  SyncSetupPreview? _preview;
  bool _includeOffline = true;
  bool _busy = false;
  String? _error;

  Future<void> _runSetup({SyncSetupPreview? preview}) async {
    final engine = ref.read(syncEngineProvider);
    final coordinator = ref.read(syncCoordinatorProvider);
    setState(() {
      _busy = true;
      _error = null;
      _preview = null;
    });
    try {
      if (preview == null) {
        final offline = ItemRepository(
          ref.read(workspaceDatabaseProvider(offlineWorkspace)),
        );
        final result = await engine.previewSetup(offline: offline);
        if (mounted) setState(() => _preview = result);
      } else {
        await engine.confirmSetup(preview, includeOffline: _includeOffline);
        await coordinator.start();
      }
    } on SyncBlockedException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      debugPrint('[sync] 首次接入失败: ${error.runtimeType}');
      if (mounted) setState(() => _error = '无法完成同步设置，请检查网络后重试');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionControllerProvider);
    final initialized = session.authenticated
        ? ref.watch(syncInitializedProvider)
        : null;
    if (initialized?.asData?.value != true || _busy) {
      final preview = _preview;
      return PopScope(
        canPop: !_busy,
        child: Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(title: const Text('云同步')),
          body: Builder(
            builder: (context) => EzEdgeFade(
              child: ListView(
                padding: ezFadeScrollPadding(context),
                children: [
                  if (!session.authenticated) ...[
                    EzPanel(
                      radius: EizhuTokens.radiusXl,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: EizhuPalette.of(context).accentBg,
                                  borderRadius: BorderRadius.circular(
                                    EizhuTokens.radiusLg,
                                  ),
                                ),
                                child: Icon(
                                  LucideIcons.shieldCheck,
                                  size: 20,
                                  color: EizhuPalette.of(context).accent,
                                ),
                              ),
                              const SizedBox(width: EizhuTokens.spaceSm),
                              Expanded(
                                child: Text(
                                  '端到端加密云同步',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: EizhuPalette.of(context).fg,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: EizhuTokens.spaceSm),
                          Text(
                            '当前服务器、凭据、分组和片段均保存在本地离线空间。登录后可在手机、平板与 Eizhu 桌面端之间安全同步，主密码仅在本地参与加密，云端无法解密你的数据。',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.55,
                              color: EizhuPalette.of(context).fg3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: EizhuTokens.spaceMd),
                    FilledButton(
                      onPressed: () => context.push('/login'),
                      child: const Text('登录并开启云同步'),
                    ),
                    const SizedBox(height: EizhuTokens.spaceSm),
                    OutlinedButton(
                      onPressed: () => context.push('/register'),
                      child: const Text('注册新账号'),
                    ),
                  ] else if (initialized?.hasError == true)
                    const EzErrorBar('无法读取本机同步状态')
                  else if (initialized?.asData?.value == null)
                    const Center(child: CircularProgressIndicator())
                  else ...[
                    const SettingsFieldRow(
                      title: '首次接入',
                      desc: '预览本机和云端数据，确认后开启端到端加密同步。',
                    ),
                    if (_error != null) EzErrorBar(_error!),
                    if (preview == null)
                      EzBusyButton(
                        label: '预览首次接入',
                        busy: _busy,
                        onPressed: () => _runSetup(),
                      )
                    else ...[
                      SettingsFieldRow(
                        title:
                            '账号本地 ${preview.accountCount} 条 · 云端 ${preview.cloudCount} 条',
                        desc: '双方都有不同版本的条目时，可在冲突列表中选择保留哪一份。',
                      ),
                      if (preview.offlineCount > 0)
                        CheckboxListTile(
                          value: _includeOffline,
                          title: Text('合并离线空间 ${preview.offlineCount} 条数据'),
                          subtitle: Text(
                            preview.overlapCount == 0
                                ? '离线空间中的原件会保留。'
                                : '与账号本地重复的 ${preview.overlapCount} 条保留账号本地版本，离线原件会保留。',
                          ),
                          controlAffinity: ListTileControlAffinity.leading,
                          onChanged: (value) =>
                              setState(() => _includeOffline = value ?? false),
                        ),
                      EzBusyButton(
                        label: '确认并开启同步',
                        busy: _busy,
                        onPressed: () => _runSetup(preview: preview),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _preview = null),
                        child: const Text('取消'),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    final pending = ref.watch(pendingCountProvider).asData?.value;
    final conflicts = ref.watch(conflictCountProvider).asData?.value ?? 0;
    final progress =
        ref.watch(syncProgressProvider).asData?.value ??
        const SyncProgress(SyncPhase.waiting);
    final lastSuccess = progress.lastSuccess;
    final label = syncStatusLabel(progress.phase, pending, conflicts);
    final p = EizhuPalette.of(context);
    final ext = EizhuExt.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('云同步')),
      body: Builder(
        builder: (context) => EzEdgeFade(
          child: ListView(
            padding: ezFadeScrollPadding(context),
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
                trailing: conflicts > 0
                    ? EzStatusPill('$conflicts', color: ext.red)
                    : null,
                onTap: conflicts > 0 ? () => _showConflicts(context) : null,
              ),
            ],
          ),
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
            Text(
              '选择保留本地修改或采用云端版本。',
              style: TextStyle(fontSize: 13, color: p.fg4),
            ),
            const SizedBox(height: EizhuTokens.spaceSm),
            Flexible(
              child: StreamBuilder(
                stream: db.select(db.syncConflictRows).watch(),
                builder: (context, snapshot) {
                  final rows = snapshot.data ?? const [];
                  if (rows.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(EizhuTokens.spaceMd),
                      child: Text(
                        '没有冲突',
                        style: TextStyle(fontSize: 13, color: p.fg4),
                      ),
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
                            Text(
                              '${row.itemType} · ${row.itemId}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: p.fg,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '本地版本与云端版本（revision ${row.remoteRevision}）不一致',
                              style: TextStyle(fontSize: 12, color: p.fg4),
                            ),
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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/entities.dart';
import '../../core/storage/file_bridge.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';
import '../terminal/ssh_proxy.dart';

/// 从 OpenSSH `~/.ssh/config` 解析出的单条主机定义。
class ParsedSshHost {
  const ParsedSshHost({
    required this.alias,
    required this.hostName,
    this.port = 22,
    this.user = 'root',
    this.proxyJump,
  });

  final String alias;
  final String hostName;
  final int port;
  final String user;
  final String? proxyJump;
}

/// 解析 OpenSSH `config` 文本：提取非通配符 Host 条目的 HostName / Port / User / ProxyJump。
List<ParsedSshHost> parseSshConfig(String text) {
  final results = <ParsedSshHost>[];
  List<String> currentAliases = const [];
  String? hostName;
  int? port;
  String? user;
  String? proxyJump;

  void flush() {
    for (final alias in currentAliases) {
      if (alias.isEmpty ||
          alias.contains('*') ||
          alias.contains('?') ||
          alias.startsWith('!')) {
        continue;
      }
      final resolvedHost = (hostName != null && hostName!.isNotEmpty)
          ? hostName!
          : alias;
      results.add(
        ParsedSshHost(
          alias: alias,
          hostName: resolvedHost,
          port: (port != null && port! >= 1 && port! <= 65535) ? port! : 22,
          user: (user != null && user!.isNotEmpty) ? user! : 'root',
          proxyJump: (proxyJump != null && proxyJump!.isNotEmpty)
              ? proxyJump
              : null,
        ),
      );
    }
    currentAliases = const [];
    hostName = null;
    port = null;
    user = null;
    proxyJump = null;
  }

  for (final rawLine in text.split(RegExp(r'\r?\n'))) {
    final trimmed = rawLine.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    // 去掉行尾注释（跳过引号内）。
    final commentIdx = trimmed.indexOf(' #');
    final line = (commentIdx > 0 ? trimmed.substring(0, commentIdx) : trimmed)
        .trim();
    final match = RegExp(r'^([A-Za-z0-9_-]+)\s*(?:=|\s+)\s*(.+)$')
        .firstMatch(line);
    if (match == null) continue;
    final key = match.group(1)!.toLowerCase();
    var value = match.group(2)!.trim();
    if (value.length >= 2 &&
        ((value.startsWith('"') && value.endsWith('"')) ||
            (value.startsWith("'") && value.endsWith("'")))) {
      value = value.substring(1, value.length - 1);
    }
    switch (key) {
      case 'host':
        flush();
        currentAliases = value
            .split(RegExp(r'\s+'))
            .where((s) => s.isNotEmpty)
            .toList();
      case 'hostname':
        hostName ??= value;
      case 'port':
        port ??= int.tryParse(value);
      case 'user':
        user ??= value;
      case 'proxyjump':
        if (value.toLowerCase() != 'none') {
          proxyJump ??= value.split(',').first.trim();
        }
    }
  }
  flush();
  return results;
}

/// 打开 SSH Config 导入弹层（支持从文件导入或直接粘贴配置内容）。
Future<void> showSshConfigImportSheet(BuildContext context) {
  return ezShowSheet<void>(
    context: context,
    title: '导入 SSH Config',
    builder: (_) => const _SshConfigImportSheet(),
  );
}

class _SshConfigImportSheet extends ConsumerStatefulWidget {
  const _SshConfigImportSheet();

  @override
  ConsumerState<_SshConfigImportSheet> createState() =>
      _SshConfigImportSheetState();
}

class _SshConfigImportSheetState extends ConsumerState<_SshConfigImportSheet> {
  final _input = TextEditingController();
  List<ParsedSshHost> _parsed = const [];
  final Set<int> _selected = {};
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _reparse(String text) {
    final items = parseSshConfig(text);
    setState(() {
      _parsed = items;
      _selected
        ..clear()
        ..addAll(List.generate(items.length, (i) => i));
    });
  }

  Future<void> _pickFile() async {
    PickedNativeFile? picked;
    try {
      picked = await NativeFileBridge.pickFile();
      if (picked == null || !mounted) return;
      final text = await picked.file.readAsString();
      if (!mounted) return;
      _input.text = text;
      _reparse(text);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('无法读取所选 SSH 配置文件')));
      }
    } finally {
      await picked?.cleanup();
    }
  }

  Future<void> _importSelected() async {
    if (_busy || _selected.isEmpty) return;
    setState(() => _busy = true);
    try {
      final chosen = [
        for (var i = 0; i < _parsed.length; i++)
          if (_selected.contains(i)) _parsed[i],
      ];
      final existing =
          ref.read(profilesProvider).asData?.value ?? const <ProfileEntity>[];
      // 先导入无跳板依赖的主机，再尽量关联 ProxyJump。
      final byAlias = <String, String>{for (final p in existing) p.name: p.id};
      for (final item in chosen) {
        String options = '';
        if (item.proxyJump != null) {
          final jumpId = byAlias[item.proxyJump!];
          if (jumpId != null) {
            options = SshProxyConfig(
              type: SshProxyType.jump,
              jumpProfileId: jumpId,
            ).mergeIntoOptions('');
          }
        }
        await ItemMutations.saveProfile(
          ref,
          emptyProfile,
          name: item.alias,
          host: item.hostName,
          port: item.port,
          username: item.user,
          authType: AuthType.password,
          tags: const [],
          note: item.proxyJump != null && options.isEmpty
              ? 'ProxyJump: ${item.proxyJump}'
              : '',
          options: options,
        );
        final updated =
            ref.read(profilesProvider).asData?.value ?? const <ProfileEntity>[];
        final created = updated
            .where((p) => p.name == item.alias && p.host == item.hostName)
            .lastOrNull;
        if (created != null) byAlias[item.alias] = created.id;
      }
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('已导入 ${chosen.length} 台服务器')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(EizhuTokens.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '粘贴 ~/.ssh/config 内容或从文件导入',
                    style: TextStyle(fontSize: 13, color: p.fg3),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _pickFile,
                  icon: const Icon(LucideIcons.fileUp, size: 15),
                  label: const Text('选择文件'),
                ),
              ],
            ),
            const SizedBox(height: EizhuTokens.spaceSm),
            EzTextField(
              controller: _input,
              label: 'SSH Config 文本',
              hint: 'Host prod\n  HostName 10.0.1.24\n  User ubuntu\n  Port 22',
              mono: true,
              maxLines: 6,
              minLines: 4,
              onChanged: _reparse,
              enabled: !_busy,
            ),
            if (_parsed.isNotEmpty) ...[
              const SizedBox(height: EizhuTokens.spaceMd),
              EzSectionHeader('识别到 ${_parsed.length} 台服务器'),
              for (var i = 0; i < _parsed.length; i++)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: _selected.contains(i),
                  title: Text(
                    _parsed[i].alias,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: p.fg,
                    ),
                  ),
                  subtitle: Text(
                    '${_parsed[i].user}@${_parsed[i].hostName}:${_parsed[i].port}${_parsed[i].proxyJump == null ? '' : ' · 跳板 ${_parsed[i].proxyJump}'}',
                    style: EizhuTheme.mono(context, size: 11.5, color: p.fg4),
                  ),
                  onChanged: _busy
                      ? null
                      : (checked) => setState(() {
                          if (checked == true) {
                            _selected.add(i);
                          } else {
                            _selected.remove(i);
                          }
                        }),
                ),
            ],
            const SizedBox(height: EizhuTokens.spaceMd),
            EzBusyButton(
              label: _selected.isEmpty
                  ? '导入服务器'
                  : '导入选中的 ${_selected.length} 台服务器',
              busy: _busy,
              onPressed: _selected.isEmpty ? null : _importSelected,
            ),
          ],
        ),
      ),
    );
  }
}

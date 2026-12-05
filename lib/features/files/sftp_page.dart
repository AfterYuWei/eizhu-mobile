import 'dart:async';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/providers.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../terminal/host_key_review.dart';
import '../terminal/session_registry.dart';
import '../terminal/ssh_session.dart';

class SftpPage extends ConsumerStatefulWidget {
  const SftpPage({super.key, required this.profileId, this.embedded = false});

  final String profileId;
  final bool embedded;

  @override
  ConsumerState<SftpPage> createState() => _SftpPageState();
}

class _SftpPageState extends ConsumerState<SftpPage> {
  static const _timeout = Duration(seconds: 20);
  static const _export = MethodChannel('eizhu/files');
  SshSession? _ownedSession;
  SftpClient? _sftp;
  SshHostKeyException? _hostKeyIssue;
  List<SftpName> _entries = const [];
  String? _path;
  String? _error;
  bool _busy = false;
  String? _downloading;
  double? _progress;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_connect());
    });
  }

  @override
  void dispose() {
    unawaited(_disconnect());
    super.dispose();
  }

  Future<void> _disconnect() async {
    final sftp = _sftp;
    final ownedSession = _ownedSession;
    _sftp = null;
    _ownedSession = null;
    try {
      await sftp?.close().timeout(_timeout);
    } catch (error) {
      debugPrint('[sftp] close: ${error.runtimeType}');
    } finally {
      await ownedSession?.dispose();
    }
  }

  Future<void> _connect() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _hostKeyIssue = null;
      _path = null;
      _entries = const [];
    });
    try {
      final registry = ref.read(sessionRegistryProvider.notifier);
      final profiles = await ref.read(profilesProvider.future);
      if (!mounted) return;
      final profile = profiles
          .where((item) => item.id == widget.profileId)
          .firstOrNull;
      if (profile == null) throw const SshConnectException('找不到服务器条目');
      final vaults = profile.vaultId == null
          ? null
          : await ref.read(vaultsProvider.future);
      if (!mounted) return;
      final auth = resolveSshAuth(
        profile,
        vault: vaults?.where((v) => v.id == profile.vaultId).firstOrNull,
      );
      final store = ref.read(secureStoreProvider);
      await _disconnect();
      if (!mounted) return;
      final active = registry.get(profile.id);
      final SshSession session;
      if (active?.status == SshSessionStatus.connected &&
          active!.session.isConnectedTo(
            profile.host,
            profile.port,
            auth.username,
          )) {
        session = active.session;
      } else {
        session = _ownedSession = SshSession(store);
        await session.connect(
          host: profile.host,
          port: profile.port,
          auth: auth,
          width: 80,
          height: 24,
          openShell: false,
        );
      }
      if (!mounted) return;
      var accepting = true;
      final SftpClient sftp;
      try {
        sftp = await session
            .openSftp()
            .then((client) async {
              if (!accepting || !mounted) await client.close();
              return client;
            })
            .timeout(_timeout);
      } finally {
        accepting = false;
      }
      if (!mounted) return;
      _sftp = sftp;
      final home = await sftp.absolute('.').timeout(_timeout);
      await _readDirectory(home);
    } on SshHostKeyException catch (issue) {
      if (mounted) setState(() => _hostKeyIssue = issue);
    } catch (error) {
      if (mounted) setState(() => _error = _describe(error));
      await _disconnect();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _readDirectory(String path) async {
    final entries = (await _sftp!.listdir(path).timeout(_timeout))
        .where((entry) {
          final name = entry.filename;
          return name.isNotEmpty &&
              name != '.' &&
              name != '..' &&
              !name.contains('/') &&
              !name.contains('\\') &&
              !name.contains('\u0000');
        })
        .toList();
    entries.sort((a, b) {
      final order = (_isDirectory(b) ? 1 : 0).compareTo(
        _isDirectory(a) ? 1 : 0,
      );
      return order == 0
          ? a.filename.toLowerCase().compareTo(b.filename.toLowerCase())
          : order;
    });
    if (mounted) {
      setState(() {
        _path = path;
        _entries = entries;
        _error = null;
      });
    }
  }

  Future<void> _browse(String path) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _readDirectory(path);
    } catch (error) {
      if (mounted) setState(() => _error = _describe(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download(SftpName entry) async {
    final sftp = _sftp;
    if (_busy || sftp == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _downloading = entry.filename;
      _progress = null;
    });
    Directory? temporary;
    try {
      final root = await getTemporaryDirectory();
      temporary = await root.createTemp('eizhu-sftp-');
      final file = File(p.join(temporary.path, entry.filename));
      final remote = await sftp
          .open(p.posix.join(_path!, entry.filename))
          .timeout(_timeout);
      try {
        final attrs = await remote.stat().timeout(_timeout);
        final length = attrs.size;
        if (attrs.mode?.type != SftpFileType.regularFile || length == null) {
          throw const SshConnectException('该条目不是可下载的普通文件');
        }
        final local = await file.open(mode: FileMode.write);
        try {
          var bytes = 0;
          var lastDisplayed = 0.0;
          await for (final chunk
              in remote.read(length: length).timeout(_timeout)) {
            if (!mounted) return;
            await local.writeFrom(chunk);
            bytes += chunk.length;
            final next = bytes / length;
            if (mounted && (next - lastDisplayed >= .01 || bytes == length)) {
              lastDisplayed = next;
              setState(() => _progress = next);
            }
          }
          if (bytes != length) {
            throw const SshConnectException('文件在下载期间发生变化，请重试');
          }
        } finally {
          await local.close();
        }
      } finally {
        await remote.close().timeout(_timeout);
      }
      if (!mounted) return;
      final saved = await _export.invokeMethod<String>('export', {
        'source': file.path,
      });
      if (mounted && saved != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('已保存到 $saved')));
      }
    } catch (error) {
      if (mounted) setState(() => _error = _describe(error));
    } finally {
      try {
        await temporary?.delete(recursive: true);
      } on FileSystemException catch (error) {
        debugPrint('[sftp] cleanup: ${error.osError?.errorCode}');
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _downloading = null;
          _progress = null;
        });
      }
    }
  }

  static bool _isDirectory(SftpName entry) =>
      entry.attr.mode?.type == SftpFileType.directory;

  String _describe(Object error) => switch (error) {
    SshConnectException(:final message) => message,
    SftpStatusError(code: SftpStatusCode.permissionDenied) =>
      '服务器拒绝了访问，请检查文件权限',
    SftpStatusError(code: SftpStatusCode.noSuchFile) => '服务器上的文件或目录已不存在',
    TimeoutException() => '服务器未响应，请检查网络连接后重试',
    PlatformException() || FileSystemException() => '无法将文件保存到所选位置',
    _ => '文件连接失败，请检查网络和服务器的 SFTP 配置',
  };

  @override
  Widget build(BuildContext context) {
    final path = _path;
    final issue = _hostKeyIssue;
    final downloading = _downloading;
    final palette = EizhuPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: const Text('服务器文件'),
        actions: [
          IconButton(
            tooltip: '重新连接文件',
            icon: const Icon(LucideIcons.refreshCw),
            onPressed: _busy ? null : _connect,
          ),
        ],
      ),
      body: issue != null
          ? HostKeyReview(
              issue: issue,
              onTrust: () async {
                final session = _ownedSession;
                if (session == null) return;
                await session.trustHostKey(issue);
                if (mounted) await _connect();
              },
            )
          : SafeArea(
              top: false,
              child: Column(
                children: [
                  if (path != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Material(
                        color: palette.elevated,
                        borderRadius: BorderRadius.circular(
                          EizhuTokens.radiusXl,
                        ),
                        child: ListTile(
                          leading: IconButton(
                            tooltip: '上一级',
                            icon: const Icon(LucideIcons.arrowUp),
                            onPressed: _busy || path == '/'
                                ? null
                                : () => _browse(p.posix.dirname(path)),
                          ),
                          title: Text(
                            path,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: EizhuTheme.mono(context, size: 12),
                          ),
                        ),
                      ),
                    ),
                  if (_busy) LinearProgressIndicator(value: _progress),
                  if (downloading != null)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        '下载 $downloading',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  if (_error case final error?)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: EzErrorBar(error),
                    ),
                  if (path != null)
                    Expanded(
                      child: _entries.isEmpty
                          ? const Center(child: Text('目录为空'))
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              itemCount: _entries.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 4),
                              itemBuilder: (context, index) {
                                final entry = _entries[index];
                                final dir = _isDirectory(entry);
                                final regular =
                                    entry.attr.mode?.type ==
                                    SftpFileType.regularFile;
                                return ListTile(
                                  minTileHeight: 52,
                                  tileColor: palette.panel,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      EizhuTokens.radiusLg,
                                    ),
                                  ),
                                  leading: Icon(
                                    dir ? LucideIcons.folder : LucideIcons.file,
                                  ),
                                  title: Text(
                                    entry.filename,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: regular
                                      ? const Icon(
                                          LucideIcons.download,
                                          size: 18,
                                        )
                                      : null,
                                  enabled: !_busy && (dir || regular),
                                  onTap: _busy
                                      ? null
                                      : dir
                                      ? () => _browse(
                                          p.posix.join(path, entry.filename),
                                        )
                                      : regular
                                      ? () => _download(entry)
                                      : null,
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

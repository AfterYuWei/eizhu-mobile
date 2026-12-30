import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/providers.dart';
import '../../core/models/entities.dart';
import '../../core/storage/file_bridge.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../terminal/host_key_review.dart';
import '../terminal/session_registry.dart';
import '../terminal/ssh_proxy.dart';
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
  static const _maxEditableBytes = 512 * 1024;
  static const _export = MethodChannel('eizhu/files');
  SshSession? _ownedSession;
  SftpClient? _sftp;
  SshHostKeyException? _hostKeyIssue;
  List<SftpName> _entries = const [];
  String? _path;
  String? _error;
  bool _busy = false;
  bool _showHidden = true;
  String? _transferLabel;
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
      final profile =
          profiles.where((item) => item.id == widget.profileId).firstOrNull ??
          registry.resolveProfile(widget.profileId);
      if (profile == null) throw const SshConnectException('找不到服务器条目');
      final vaults = profile.vaultId == null
          ? null
          : await ref.read(vaultsProvider.future);
      if (!mounted) return;
      final auth = resolveSshAuth(
        profile,
        vault: vaults?.where((v) => v.id == profile.vaultId).firstOrNull,
      );
      final proxy = SshProxyConfig.fromOptions(profile.options);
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
          proxy: proxy,
          proxyPassword: profile.proxyPassword,
          profileId: profile.id,
          resolveJumpProfile: (jumpId) async {
            final jp = profiles.where((x) => x.id == jumpId).firstOrNull;
            if (jp == null) return null;
            final jv = jp.vaultId == null
                ? null
                : await ref.read(itemRepositoryProvider).getVault(jp.vaultId!);
            return (profile: jp, vault: jv);
          },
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

  Future<void> _upload() async {
    final sftp = _sftp;
    final dirPath = _path;
    if (_busy || sftp == null || dirPath == null) return;
    PickedNativeFile? picked;
    try {
      picked = await NativeFileBridge.pickFile();
      if (picked == null || !mounted) return;
      final total = await picked.file.length();
      setState(() {
        _busy = true;
        _error = null;
        _transferLabel = '正在上传 ${picked!.name}';
        _progress = total == 0 ? 1.0 : 0.0;
      });
      final remotePath = p.posix.join(dirPath, picked.name);
      final remote = await sftp
          .open(
            remotePath,
            mode:
                SftpFileOpenMode.create |
                SftpFileOpenMode.write |
                SftpFileOpenMode.truncate,
          )
          .timeout(_timeout);
      try {
        var uploaded = 0;
        var lastShown = 0.0;
        await remote.write(
          picked.file.openRead().map((chunk) {
            final bytes = Uint8List.fromList(chunk);
            uploaded += bytes.length;
            if (total > 0 && mounted) {
              final next = (uploaded / total).clamp(0.0, 1.0);
              if (next - lastShown >= 0.02 || uploaded == total) {
                lastShown = next;
                setState(() => _progress = next);
              }
            }
            return bytes;
          }),
        );
      } finally {
        await remote.close().timeout(_timeout);
      }
      await _readDirectory(dirPath);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('已上传 ${picked.name}')));
      }
    } catch (error) {
      if (mounted) setState(() => _error = _describe(error));
    } finally {
      await picked?.cleanup();
      if (mounted) {
        setState(() {
          _busy = false;
          _transferLabel = null;
          _progress = null;
        });
      }
    }
  }

  Future<void> _createFolder() async {
    final sftp = _sftp;
    final dirPath = _path;
    if (_busy || sftp == null || dirPath == null) return;
    final name = await _promptName(
      title: '新建文件夹',
      label: '文件夹名称',
      hint: '例如：backups',
    );
    if (name == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await sftp.mkdir(p.posix.join(dirPath, name)).timeout(_timeout);
      await _readDirectory(dirPath);
    } catch (error) {
      if (mounted) setState(() => _error = _describe(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _renameEntry(SftpName entry) async {
    final sftp = _sftp;
    final dirPath = _path;
    if (_busy || sftp == null || dirPath == null) return;
    final nextName = await _promptName(
      title: '重命名',
      label: '新名称',
      initial: entry.filename,
    );
    if (nextName == null || nextName == entry.filename || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await sftp
          .rename(
            p.posix.join(dirPath, entry.filename),
            p.posix.join(dirPath, nextName),
          )
          .timeout(_timeout);
      await _readDirectory(dirPath);
    } catch (error) {
      if (mounted) setState(() => _error = _describe(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteEntry(SftpName entry) async {
    final sftp = _sftp;
    final dirPath = _path;
    if (_busy || sftp == null || dirPath == null) return;
    final dir = _isDirectory(entry);
    final confirmed = await ezConfirmDialog(
      context,
      title: dir ? '删除文件夹' : '删除文件',
      message: dir
          ? '确定删除空文件夹「${entry.filename}」？此操作不可撤销。'
          : '确定删除「${entry.filename}」？此操作不可撤销。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final target = p.posix.join(dirPath, entry.filename);
      if (dir) {
        await sftp.rmdir(target).timeout(_timeout);
      } else {
        await sftp.remove(target).timeout(_timeout);
      }
      await _readDirectory(dirPath);
    } catch (error) {
      if (mounted) setState(() => _error = _describe(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editTextFile(SftpName entry) async {
    final sftp = _sftp;
    final dirPath = _path;
    if (_busy || sftp == null || dirPath == null) return;
    final remotePath = p.posix.join(dirPath, entry.filename);
    setState(() {
      _busy = true;
      _error = null;
      _transferLabel = '正在读取 ${entry.filename}';
      _progress = null;
    });
    String? text;
    try {
      final remote = await sftp.open(remotePath).timeout(_timeout);
      try {
        final attrs = await remote.stat().timeout(_timeout);
        final length = attrs.size ?? 0;
        if (length > _maxEditableBytes) {
          throw const SshConnectException('文件超过 512 KB，请使用「下载到本地」查看');
        }
        final bytes = await remote.readBytes().timeout(_timeout);
        text = utf8.decode(bytes, allowMalformed: false);
      } finally {
        await remote.close().timeout(_timeout);
      }
    } on FormatException {
      if (mounted) {
        setState(() => _error = '该文件包含非 UTF-8 二进制内容，不支持在线文本编辑');
      }
    } catch (error) {
      if (mounted) setState(() => _error = _describe(error));
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _transferLabel = null;
          _progress = null;
        });
      }
    }
    if (text == null || !mounted) return;
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _SftpTextEditorPage(
          filename: entry.filename,
          remotePath: remotePath,
          initialContent: text!,
          onSave: (content) async {
            final file = await sftp
                .open(
                  remotePath,
                  mode:
                      SftpFileOpenMode.create |
                      SftpFileOpenMode.write |
                      SftpFileOpenMode.truncate,
                )
                .timeout(_timeout);
            try {
              final encoded = Uint8List.fromList(utf8.encode(content));
              await file.writeBytes(encoded).timeout(_timeout);
            } finally {
              await file.close().timeout(_timeout);
            }
          },
        ),
      ),
    );
    if (updated == true && mounted) {
      await _browse(dirPath);
    }
  }

  Future<void> _download(SftpName entry) async {
    final sftp = _sftp;
    if (_busy || sftp == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _transferLabel = '正在下载 ${entry.filename}';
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
            final next = length == 0 ? 1.0 : bytes / length;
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
          _transferLabel = null;
          _progress = null;
        });
      }
    }
  }

  Future<String?> _promptName({
    required String title,
    required String label,
    String? hint,
    String initial = '',
  }) {
    final controller = TextEditingController(text: initial);
    return ezShowSheet<String>(
      context: context,
      title: title,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(EizhuTokens.spaceLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EzTextField(
                controller: controller,
                label: label,
                hint: hint,
                mono: true,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) {
                  final v = controller.text.trim();
                  if (v.isNotEmpty && !v.contains('/')) {
                    Navigator.of(sheetContext).pop(v);
                  }
                },
              ),
              const SizedBox(height: EizhuTokens.spaceMd),
              EzBusyButton(
                label: '确认',
                onPressed: () {
                  final v = controller.text.trim();
                  if (v.isEmpty || v.contains('/')) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('名称不能为空且不能包含 /')),
                    );
                    return;
                  }
                  Navigator.of(sheetContext).pop(v);
                },
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(controller.dispose);
  }

  void _openEntryActions(SftpName entry) {
    final dir = _isDirectory(entry);
    final regular = entry.attr.mode?.type == SftpFileType.regularFile;
    ezShowSheet<void>(
      context: context,
      title: entry.filename,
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
            if (regular) ...[
              EzSheetAction(
                icon: LucideIcons.filePenLine,
                label: '查看 / 编辑文本',
                subtitle: '支持 512 KB 以内的 UTF-8 配置文件与脚本',
                onTap: () {
                  Navigator.pop(sheetContext);
                  unawaited(_editTextFile(entry));
                },
              ),
              EzSheetAction(
                icon: LucideIcons.download,
                label: '下载到本地',
                onTap: () {
                  Navigator.pop(sheetContext);
                  unawaited(_download(entry));
                },
              ),
            ],
            if (dir)
              EzSheetAction(
                icon: LucideIcons.folderOpen,
                label: '打开文件夹',
                onTap: () {
                  Navigator.pop(sheetContext);
                  unawaited(_browse(p.posix.join(_path!, entry.filename)));
                },
              ),
            EzSheetAction(
              icon: LucideIcons.squarePen,
              label: '重命名',
              onTap: () {
                Navigator.pop(sheetContext);
                unawaited(_renameEntry(entry));
              },
            ),
            EzSheetAction(
              icon: LucideIcons.trash2,
              label: dir ? '删除文件夹' : '删除文件',
              danger: true,
              onTap: () {
                Navigator.pop(sheetContext);
                unawaited(_deleteEntry(entry));
              },
            ),
          ],
        ),
      ),
    );
  }

  static bool _isDirectory(SftpName entry) =>
      entry.attr.mode?.type == SftpFileType.directory;

  static String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  static String _entryMeta(SftpName entry) {
    final parts = <String>[];
    final dir = _isDirectory(entry);
    final size = entry.attr.size;
    if (dir) {
      parts.add('文件夹');
    } else if (size != null) {
      parts.add(_formatSize(size));
    }
    final mtime = entry.attr.modifyTime;
    if (mtime != null && mtime > 0) {
      final dt = DateTime.fromMillisecondsSinceEpoch(mtime * 1000).toLocal();
      parts.add(DateFormat('yyyy-MM-dd HH:mm').format(dt));
    }
    return parts.join(' · ');
  }

  String _describe(Object error) => switch (error) {
    SshConnectException(:final message) => message,
    SftpStatusError(code: SftpStatusCode.permissionDenied) =>
      '服务器拒绝了访问，请检查文件权限',
    SftpStatusError(code: SftpStatusCode.noSuchFile) => '服务器上的文件或目录已不存在',
    SftpStatusError(code: SftpStatusCode.failure) => '操作失败（若删除目录，请确认目录为空）',
    TimeoutException() => '服务器未响应，请检查网络连接后重试',
    PlatformException() || FileSystemException() => '无法读取或保存本地文件',
    _ => '文件连接失败，请检查网络和服务器的 SFTP 配置',
  };

  @override
  Widget build(BuildContext context) {
    final path = _path;
    final issue = _hostKeyIssue;
    final transferLabel = _transferLabel;
    final palette = EizhuPalette.of(context);
    final profiles =
        ref.watch(profilesProvider).asData?.value ?? const <ProfileEntity>[];
    final profile =
        profiles.where((item) => item.id == widget.profileId).firstOrNull ??
        ref
            .read(sessionRegistryProvider.notifier)
            .resolveProfile(widget.profileId);
    final visibleEntries = _showHidden
        ? _entries
        : _entries.where((e) => !e.filename.startsWith('.')).toList();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('服务器文件'),
            if (profile != null)
              Text(
                profile.name.isEmpty ? profile.host : profile.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: palette.fg4),
              ),
          ],
        ),
        actions: [
          if (path != null) ...[
            IconButton(
              tooltip: '上传文件',
              icon: const Icon(LucideIcons.upload, size: 18),
              onPressed: _busy ? null : _upload,
            ),
            IconButton(
              tooltip: '新建文件夹',
              icon: const Icon(LucideIcons.folderPlus, size: 18),
              onPressed: _busy ? null : _createFolder,
            ),
          ],
          IconButton(
            tooltip: _showHidden ? '隐藏点文件' : '显示隐藏文件',
            icon: Icon(
              _showHidden ? LucideIcons.eye : LucideIcons.eyeOff,
              size: 18,
            ),
            onPressed: () => setState(() => _showHidden = !_showHidden),
          ),
          IconButton(
            tooltip: '重新连接文件',
            icon: const Icon(LucideIcons.refreshCw, size: 18),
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
              bottom: false,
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
                          dense: true,
                          leading: IconButton(
                            tooltip: '上一级',
                            icon: const Icon(LucideIcons.arrowUp, size: 18),
                            onPressed: _busy || path == '/'
                                ? null
                                : () => _browse(p.posix.dirname(path)),
                          ),
                          title: Text(
                            path,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: EizhuTheme.mono(context, size: 12.5),
                          ),
                          trailing: IconButton(
                            tooltip: '复制路径',
                            icon: Icon(
                              LucideIcons.copy,
                              size: 16,
                              color: palette.fg4,
                            ),
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: path),
                              );
                              HapticFeedback.lightImpact();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('已复制当前路径')),
                                );
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  if (_busy) LinearProgressIndicator(value: _progress),
                  if (transferLabel != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.arrowUpDown,
                            size: 15,
                            color: palette.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '$transferLabel${_progress != null ? '（${(_progress! * 100).round()}%）' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: palette.fg2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_error case final error?)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          EzErrorBar(error),
                          if (path == null) ...[
                            const SizedBox(height: EizhuTokens.spaceSm),
                            EzBusyButton(
                              label: '重试连接',
                              busy: _busy,
                              onPressed: _connect,
                            ),
                          ],
                        ],
                      ),
                    ),
                  if (path != null)
                    Expanded(
                      child: visibleEntries.isEmpty
                          ? EzEmptyState(
                              icon: LucideIcons.folderOpen,
                              title: _entries.isEmpty ? '目录为空' : '无可见文件',
                              message: _entries.isEmpty
                                  ? '可点右上角上传文件或新建文件夹'
                                  : '当前目录中仅包含隐藏文件',
                            )
                          : EzEdgeFade(
                              topInset: 0,
                              fadeExtent: 20,
                              child: RefreshIndicator(
                                onRefresh: () => _browse(path),
                                child: ListView.separated(
                                  padding: EdgeInsets.fromLTRB(
                                    16,
                                    6,
                                    16,
                                    24 + MediaQuery.paddingOf(context).bottom,
                                  ),
                                  itemCount: visibleEntries.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 6),
                                  itemBuilder: (context, index) {
                                    final entry = visibleEntries[index];
                                    final dir = _isDirectory(entry);
                                    final regular =
                                        entry.attr.mode?.type ==
                                        SftpFileType.regularFile;
                                    final meta = _entryMeta(entry);
                                    return EzPanel(
                                      padding: EdgeInsets.zero,
                                      radius: EizhuTokens.radiusLg,
                                      child: EzListRow(
                                        icon: dir
                                            ? LucideIcons.folder
                                            : LucideIcons.file,
                                        iconColor: dir
                                            ? palette.accent
                                            : palette.fg3,
                                        title: entry.filename,
                                        subtitle: meta.isEmpty ? null : meta,
                                        showChevron: false,
                                        trailing: IconButton(
                                          tooltip: '文件操作',
                                          icon: Icon(
                                            LucideIcons.ellipsis,
                                            size: 18,
                                            color: palette.fg4,
                                          ),
                                          onPressed: _busy
                                              ? null
                                              : () => _openEntryActions(entry),
                                        ),
                                        onTap: _busy
                                            ? null
                                            : dir
                                            ? () => _browse(
                                                p.posix.join(
                                                  path,
                                                  entry.filename,
                                                ),
                                              )
                                            : regular
                                            ? () => _openEntryActions(entry)
                                            : null,
                                        onLongPress: _busy
                                            ? null
                                            : () => _openEntryActions(entry),
                                        borderRadius: BorderRadius.circular(
                                          EizhuTokens.radiusLg,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                    ),
                ],
              ),
            ),
    );
  }
}

/// 远程小文本/配置文件在线编辑器（支持保存回远端 SFTP）。
class _SftpTextEditorPage extends StatefulWidget {
  const _SftpTextEditorPage({
    required this.filename,
    required this.remotePath,
    required this.initialContent,
    required this.onSave,
  });

  final String filename;
  final String remotePath;
  final String initialContent;
  final Future<void> Function(String content) onSave;

  @override
  State<_SftpTextEditorPage> createState() => _SftpTextEditorPageState();
}

class _SftpTextEditorPageState extends State<_SftpTextEditorPage> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialContent,
  );
  bool _dirty = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(_controller.text);
      if (mounted) {
        setState(() => _dirty = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('文件已保存至服务器')));
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (mounted) setState(() => _error = '保存失败：$error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _dirty ? '${widget.filename} •' : widget.filename,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              widget.remotePath,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EizhuTheme.mono(context, size: 11, color: p.fg4),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: EizhuTokens.spaceXs),
            child: TextButton(
              onPressed: (_saving || !_dirty) ? null : _save,
              child: Text(_saving ? '保存中…' : '保存'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: EzErrorBar(_error!),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: EzPanel(
                  padding: const EdgeInsets.all(12),
                  radius: EizhuTokens.radiusXl,
                  child: TextField(
                    controller: _controller,
                    expands: true,
                    maxLines: null,
                    minLines: null,
                    textAlignVertical: TextAlignVertical.top,
                    autocorrect: false,
                    enableSuggestions: false,
                    smartDashesType: SmartDashesType.disabled,
                    smartQuotesType: SmartQuotesType.disabled,
                    onChanged: (_) {
                      if (!_dirty) setState(() => _dirty = true);
                    },
                    style: EizhuTheme.mono(
                      context,
                      size: 13,
                      height: 1.5,
                      color: p.fg,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

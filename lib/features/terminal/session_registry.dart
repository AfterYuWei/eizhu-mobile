import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:xterm/core.dart';

import '../../core/models/entities.dart';
import '../../app/providers.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';
import '../servers/server_icons.dart';
import 'ssh_session.dart';

/// SSH 会话运行状态。
enum SshSessionStatus { connecting, connected, failed, closed }

/// 一条注册在案的 SSH 会话（不可变快照；[session]/[terminal] 为稳定引用）。
class ActiveSession {
  final String profileId;
  final SshSession session;

  /// 终端滚动缓冲（归注册表所有：离开终端页后输出仍持续累积）。
  final Terminal terminal;
  final SshSessionStatus status;

  /// 连接阶段文案（仅 connecting 态有意义，供 loading 展示）。
  final String? stage;
  final String? error;
  final SshHostKeyException? hostKeyIssue;
  final DateTime startedAt;

  const ActiveSession({
    required this.profileId,
    required this.session,
    required this.terminal,
    required this.status,
    required this.startedAt,
    this.stage,
    this.error,
    this.hostKeyIssue,
  });

  ActiveSession copyWith({
    SshSessionStatus? status,
    String? stage,
    bool clearStage = false,
    String? error,
    SshHostKeyException? hostKeyIssue,
    bool clearError = false,
  }) {
    return ActiveSession(
      profileId: profileId,
      session: session,
      terminal: terminal,
      status: status ?? this.status,
      stage: clearStage ? null : (stage ?? this.stage),
      error: clearError ? null : (error ?? this.error),
      hostKeyIssue: clearError ? null : (hostKeyIssue ?? this.hostKeyIssue),
      startedAt: startedAt,
    );
  }
}

/// 全局 SSH 会话注册表：持有全部会话（连接 + 终端缓冲），页面进出不销毁；
/// 「会话」标签页据此列出并返回已连接会话。
class SessionRegistry extends Notifier<List<ActiveSession>> {
  final Map<String, ActiveSession> _entries = {};
  final Map<String, StreamSubscription<String>> _outputSubs = {};

  @override
  List<ActiveSession> build() => const [];

  /// 取已有条目（不创建）。
  ActiveSession? get(String profileId) => _entries[profileId];

  /// 激活已有终端时保留其输出和连接状态。
  Future<void> open(String profileId) async {
    if (_entries.containsKey(profileId)) return;
    final workspace = ref.read(workspaceProvider);
    if (ref.read(profilesProvider).isLoading) {
      try {
        await ref.read(profilesProvider.future);
      } catch (error) {
        debugPrint('[ssh] profiles unavailable: ${error.runtimeType}');
        return;
      }
      if (!ref.mounted || ref.read(workspaceProvider) != workspace) return;
    }
    if (!_entries.containsKey(profileId)) await _create(profileId);
  }

  /// 强制重建连接（手动重连）。
  Future<void> reconnect(String profileId) async {
    if (_entries[profileId]?.status == SshSessionStatus.connecting) return;
    if (ref
            .read(profilesProvider)
            .asData
            ?.value
            .any((profile) => profile.id == profileId) !=
        true) {
      return;
    }
    final existing = _entries.remove(profileId);
    if (existing != null) unawaited(_disposeEntry(existing));
    await _create(profileId);
  }

  Future<void> trustHostKey(String profileId) async {
    final entry = _entries[profileId];
    final issue = entry?.hostKeyIssue;
    if (entry == null || issue == null) return;
    final profile = ref
        .read(profilesProvider)
        .asData
        ?.value
        .where((p) => p.id == profileId)
        .firstOrNull;
    if (profile == null ||
        profile.host != issue.host ||
        profile.port != issue.port) {
      throw const SshConnectException('服务器地址已更改，请重新连接');
    }
    await entry.session.trustHostKey(issue);
    if (identical(_entries[profileId]?.session, entry.session)) {
      await reconnect(profileId);
    }
  }

  /// 断开并移除会话。
  Future<void> close(String profileId) async {
    final existing = _entries.remove(profileId);
    if (existing == null) return;
    _publish();
    await _disposeEntry(existing);
  }

  /// 断开全部会话（注销时调用）。
  Future<void> clearAll() async {
    await Future.wait(_entries.keys.toList().map(close));
  }

  Future<void> _create(String profileId) async {
    final profiles =
        ref.read(profilesProvider).asData?.value ?? const <ProfileEntity>[];
    final profile = profiles.where((p) => p.id == profileId).firstOrNull;
    if (profile == null) return; // 页面自会提示「找不到服务器条目」。

    final session = SshSession(ref.read(secureStoreProvider));
    final terminal = Terminal(maxLines: 10000)..onOutput = session.write;
    final entry = ActiveSession(
      profileId: profileId,
      session: session,
      terminal: terminal,
      status: SshSessionStatus.connecting,
      startedAt: DateTime.now(),
    );
    _entries[profileId] = entry;
    _publish();

    // 输出管道由注册表持有：离开终端页后 scrollback 仍持续累积。
    _outputSubs[profileId] = const Utf8Decoder(allowMalformed: true)
        .bind(session.output)
        .listen(terminal.write);

    unawaited(session.done.then((_) => _markClosed(profileId, session)));

    try {
      VaultEntity? vault;
      final vaultId = profile.vaultId;
      if (profile.authType == AuthType.vault && vaultId != null) {
        final workspace = ref.read(workspaceProvider);
        try {
          vault = await ref.read(itemRepositoryProvider).getVault(vaultId);
        } catch (error) {
          debugPrint('[ssh] vaults unavailable: ${error.runtimeType}');
          throw const SshConnectException('凭据加载失败，请重试');
        }
        if (!ref.mounted || !identical(_entries[profileId]?.session, session)) {
          return;
        }
        if (ref.read(workspaceProvider) != workspace) {
          await close(profileId);
          return;
        }
      }
      final auth = resolveSshAuth(profile, vault: vault);
      await session.connect(
        host: profile.host,
        port: profile.port,
        auth: auth,
        width: 80,
        height: 24,
        log: (m) => debugPrint(m),
        onStage: (stage) {
          // 迟到阶段上报防护：仅当前条目仍指向本次连接时更新。
          final entry = _entries[profileId];
          if (entry == null || !identical(entry.session, session)) return;
          _patch(profileId, (s) => s.copyWith(stage: stage));
        },
      );
      final current = _entries[profileId];
      if (!identical(current?.session, session) ||
          current?.status != SshSessionStatus.connecting) {
        return;
      }
      _patch(
        profileId,
        (s) => s.copyWith(
          status: SshSessionStatus.connected,
          clearError: true,
          clearStage: true,
        ),
      );
      // 连接成功后系统识别图标（与桌面端同一探测/判定），失败静默。
      unawaited(_detectAndApplyIcon(profileId, session));
    } on SshConnectException catch (e) {
      debugPrint('[ssh] failed: ${e.message}');
      _failConnect(
        profileId,
        session,
        e.message,
        hostKeyIssue: e is SshHostKeyException ? e : null,
      );
    } catch (e, st) {
      debugPrint('[ssh] failed: $e\n$st');
      _failConnect(profileId, session, '连接失败：$e');
    }
  }

  /// 连接成功后系统识别（与桌面端同款判定：仅空/`server`/`os-` 前缀的
  /// 自动管理图标会被更新，手动语义图标永不覆盖）。识别失败静默。
  Future<void> _detectAndApplyIcon(String profileId, SshSession session) async {
    final key = await session.detectIconKey(log: (m) => debugPrint(m));
    if (key == null) return;
    // 迟到防护：识别期间重连/断开后，旧会话的结果不再落库。
    final entry = _entries[profileId];
    if (entry == null || !identical(entry.session, session)) return;
    final profiles =
        ref.read(profilesProvider).asData?.value ?? const <ProfileEntity>[];
    final latest = profiles.where((p) => p.id == profileId).firstOrNull;
    if (latest == null ||
        !isAutoManagedServerIcon(latest.icon) ||
        latest.icon == key) {
      return;
    }
    try {
      await ItemMutations.updateDetectedIcon(
        ref.read(syncEngineProvider),
        latest,
        key,
      );
    } catch (e) {
      debugPrint('[ssh] icon persist failed: $e');
    }
  }

  /// 连接失败：仅当前条目仍指向本次连接时标记（避免旧尝试的迟到失败
  /// 污染重连后的新条目），并释放半开的连接资源；条目保留供重试。
  void _failConnect(
    String profileId,
    SshSession session,
    String message, {
    SshHostKeyException? hostKeyIssue,
  }) {
    final entry = _entries[profileId];
    if (entry == null || !identical(entry.session, session)) return;
    _patch(
      profileId,
      (s) => s.copyWith(
        status: SshSessionStatus.failed,
        error: message,
        hostKeyIssue: hostKeyIssue,
        clearStage: true,
      ),
    );
    _outputSubs.remove(profileId)?.cancel();
    unawaited(session.dispose());
  }

  /// 连接结束（远端断开/shell 退出）：仅在仍是当前条目时标记，避免误伤重连后的新会话。
  void _markClosed(String profileId, SshSession session) {
    final entry = _entries[profileId];
    if (entry == null ||
        !identical(entry.session, session) ||
        entry.status == SshSessionStatus.failed) {
      return;
    }
    entry.terminal.write('\r\n\x1b[90m[会话已结束]\x1b[0m\r\n');
    _patch(
      profileId,
      (e) => e.copyWith(
        status: SshSessionStatus.closed,
        error: e.error ?? '连接已断开',
        clearStage: true,
      ),
    );
  }

  Future<void> _disposeEntry(ActiveSession entry) async {
    _outputSubs.remove(entry.profileId)?.cancel();
    await entry.session.dispose();
  }

  void _patch(
    String profileId,
    ActiveSession Function(ActiveSession) transform,
  ) {
    final entry = _entries[profileId];
    if (entry == null) return;
    _entries[profileId] = transform(entry);
    _publish();
  }

  void _publish() {
    state = _entries.values.toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  }
}

final NotifierProvider<SessionRegistry, List<ActiveSession>>
sessionRegistryProvider =
    NotifierProvider<SessionRegistry, List<ActiveSession>>(SessionRegistry.new);

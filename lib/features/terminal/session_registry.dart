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
  final DateTime startedAt;

  const ActiveSession({
    required this.profileId,
    required this.session,
    required this.terminal,
    required this.status,
    required this.startedAt,
    this.stage,
    this.error,
  });

  ActiveSession copyWith({
    SshSessionStatus? status,
    String? stage,
    bool clearStage = false,
    String? error,
    bool clearError = false,
  }) {
    return ActiveSession(
      profileId: profileId,
      session: session,
      terminal: terminal,
      status: status ?? this.status,
      stage: clearStage ? null : (stage ?? this.stage),
      error: clearError ? null : (error ?? this.error),
      startedAt: startedAt,
    );
  }
}

/// 全局 SSH 会话注册表：持有全部会话（连接 + 终端缓冲），页面进出不销毁；
/// 「会话」标签页据此列出并返回已连接会话。
class SessionRegistry extends Notifier<List<ActiveSession>> {
  final Map<String, ActiveSession> _entries = {};
  final Map<String, StreamSubscription<Uint8List>> _outputSubs = {};

  @override
  List<ActiveSession> build() => const [];

  /// 取已有条目（不创建）。
  ActiveSession? get(String profileId) => _entries[profileId];

  /// 幂等打开：活跃（connecting/connected）条目直接复用；失败/已断开则重建连接。
  Future<void> open(String profileId) async {
    final existing = _entries[profileId];
    if (existing != null &&
        (existing.status == SshSessionStatus.connecting ||
            existing.status == SshSessionStatus.connected)) {
      return;
    }
    await _recreate(profileId);
  }

  /// 强制重建连接（手动重连）。
  Future<void> reconnect(String profileId) => _recreate(profileId);

  /// 清掉旧条目（含输出订阅与连接）后新建。
  Future<void> _recreate(String profileId) async {
    final existing = _entries.remove(profileId);
    if (existing != null) await _disposeEntry(existing);
    await _create(profileId);
  }

  /// 断开并移除会话。
  Future<void> close(String profileId) async {
    final existing = _entries.remove(profileId);
    if (existing == null) return;
    await _disposeEntry(existing);
    _publish();
  }

  /// 断开全部会话（注销时调用）。
  Future<void> clearAll() async {
    for (final id in _entries.keys.toList()) {
      await close(id);
    }
  }

  Future<void> _create(String profileId) async {
    final profiles = ref.read(profilesProvider).value ?? const <ProfileEntity>[];
    final profile = profiles.where((p) => p.id == profileId).firstOrNull;
    if (profile == null) return; // 页面自会提示「找不到服务器条目」。

    final session = SshSession();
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
    _outputSubs[profileId] = session.output.listen((bytes) {
      terminal.write(utf8.decode(bytes, allowMalformed: true));
    });

    unawaited(session.done.then((_) => _markClosed(profileId, session)));

    try {
      // 解析认证材料（vault 类型需加载对应凭据）。
      final auth = _resolveAuth(profile);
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
      _patch(profileId, (s) => s.copyWith(
          status: SshSessionStatus.connected, clearError: true, clearStage: true));
      // 连接成功后系统识别图标（与桌面端同一探测/判定），失败静默。
      unawaited(_detectAndApplyIcon(profileId, session));
    } on SshConnectException catch (e) {
      debugPrint('[ssh] failed: ${e.message}');
      _failConnect(profileId, session, e.message);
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
    final profiles = ref.read(profilesProvider).value ?? const <ProfileEntity>[];
    final latest = profiles.where((p) => p.id == profileId).firstOrNull;
    if (latest == null || !isAutoManagedServerIcon(latest.icon) || latest.icon == key) {
      return;
    }
    try {
      await ItemMutations.updateDetectedIcon(ref.read(syncEngineProvider), latest, key);
    } catch (e) {
      debugPrint('[ssh] icon persist failed: $e');
    }
  }

  /// 连接失败：仅当前条目仍指向本次连接时标记（避免旧尝试的迟到失败
  /// 污染重连后的新条目），并释放半开的连接资源；条目保留供重试。
  void _failConnect(String profileId, SshSession session, String message) {
    final entry = _entries[profileId];
    if (entry == null || !identical(entry.session, session)) return;
    _patch(profileId, (s) => s.copyWith(
        status: SshSessionStatus.failed, error: message, clearStage: true));
    _outputSubs.remove(profileId)?.cancel();
    unawaited(session.dispose());
  }

  /// 连接结束（远端断开/shell 退出）：仅在仍是当前条目时标记，避免误伤重连后的新会话。
  void _markClosed(String profileId, SshSession session) {
    final entry = _entries[profileId];
    if (entry == null || !identical(entry.session, session)) return;
    entry.terminal.write('\r\n\x1b[90m[会话已结束]\x1b[0m\r\n');
    _patch(profileId, (e) => e.copyWith(
        status: SshSessionStatus.closed,
        error: e.error ?? '连接已断开',
        clearStage: true));
  }

  SshAuth _resolveAuth(ProfileEntity profile) {
    if (profile.authType == AuthType.vault) {
      final vaults = ref.read(vaultsProvider).value ?? const <VaultEntity>[];
      final vault = vaults.where((v) => v.id == profile.vaultId).firstOrNull;
      return resolveSshAuth(profile, vault: vault);
    }
    return resolveSshAuth(profile);
  }

  Future<void> _disposeEntry(ActiveSession entry) async {
    _outputSubs.remove(entry.profileId)?.cancel();
    await entry.session.dispose();
  }

  void _patch(String profileId, ActiveSession Function(ActiveSession) transform) {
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

final NotifierProvider<SessionRegistry, List<ActiveSession>> sessionRegistryProvider =
    NotifierProvider<SessionRegistry, List<ActiveSession>>(SessionRegistry.new);

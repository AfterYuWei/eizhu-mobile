import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:xterm/core.dart';

import '../../app/providers.dart';
import '../../core/models/entities.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';
import '../servers/server_icons.dart';
import 'port_forward.dart';
import 'ssh_proxy.dart';
import 'ssh_session.dart';

/// SSH 会话运行状态。
enum SshSessionStatus { connecting, connected, failed, closed }

/// 一条注册在案的 SSH 会话（不可变快照；[session]/[terminal]/[forwards] 为稳定引用）。
class ActiveSession {
  final String profileId;
  final SshSession session;

  /// 终端滚动缓冲（归注册表所有：离开终端页后输出仍持续累积）。
  final Terminal terminal;

  /// 挂载在当前连接上的端口转发隧道管理器。
  final PortForwardManager forwards;

  /// 若为「快速连接」创建的临时会话，保存其内存配置（不写入同步库）。
  final ProfileEntity? ephemeralProfile;

  final SshSessionStatus status;

  /// 连接阶段文案（仅 connecting 态有意义，供 loading 展示）。
  final String? stage;
  final String? error;
  final SshHostKeyException? hostKeyIssue;
  final DateTime startedAt;

  ActiveSession({
    required this.profileId,
    required this.session,
    required this.terminal,
    required this.status,
    required this.startedAt,
    PortForwardManager? forwards,
    this.ephemeralProfile,
    this.stage,
    this.error,
    this.hostKeyIssue,
  }) : forwards = forwards ?? PortForwardManager();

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
      forwards: forwards,
      ephemeralProfile: ephemeralProfile,
      status: status ?? this.status,
      stage: clearStage ? null : (stage ?? this.stage),
      error: clearError ? null : (error ?? this.error),
      hostKeyIssue: clearError ? null : (hostKeyIssue ?? this.hostKeyIssue),
      startedAt: startedAt,
    );
  }
}

/// 全局 SSH 会话注册表：持有全部会话（连接 + 终端缓冲 + 端口转发 + 临时快速连接），
/// 页面进出不销毁；「会话」标签页据此列出并返回已连接会话。
class SessionRegistry extends Notifier<List<ActiveSession>> {
  final Map<String, ActiveSession> _entries = {};
  final Map<String, ProfileEntity> _ephemeralProfiles = {};
  final Map<String, StreamSubscription<String>> _outputSubs = {};
  int _preferredWidth = 80;
  int _preferredHeight = 24;

  @override
  List<ActiveSession> build() => const [];

  /// 记录终端视口估算的行列尺寸，供新建或重连会话首次协商 PTY 尺寸使用，
  /// 避免手机窄屏下先按 80×24 输出 MOTD 再重排导致顶部数行被卷出视口。
  void setPreferredSize(int width, int height) {
    _preferredWidth = width.clamp(40, 300);
    _preferredHeight = height.clamp(6, 200);
  }

  /// 取已有条目（不创建）。
  ActiveSession? get(String profileId) => _entries[profileId];

  /// 登记一个临时快速连接 profile（不落库），返回其临时 profileId。
  String registerEphemeral(ProfileEntity profile) {
    _ephemeralProfiles[profile.id] = profile;
    return profile.id;
  }

  /// 按 ID 解析 profile（优先正式列表，其次快速连接临时配置）。
  ProfileEntity? resolveProfile(String profileId) {
    final profiles =
        ref.read(profilesProvider).asData?.value ?? const <ProfileEntity>[];
    return profiles.where((p) => p.id == profileId).firstOrNull ??
        _ephemeralProfiles[profileId];
  }

  /// 激活已有终端时保留其输出和连接状态。
  Future<void> open(String profileId) async {
    if (_entries.containsKey(profileId)) return;
    final workspace = ref.read(workspaceProvider);
    if (!_ephemeralProfiles.containsKey(profileId) &&
        ref.read(profilesProvider).isLoading) {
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

  /// 强制重建连接（手动重连或回到前台自动重连）。
  Future<void> reconnect(String profileId) async {
    if (_entries[profileId]?.status == SshSessionStatus.connecting) return;
    if (resolveProfile(profileId) == null) return;
    final existing = _entries.remove(profileId);
    if (existing != null) unawaited(_disposeEntry(existing));
    await _create(profileId);
  }

  Future<void> trustHostKey(String profileId) async {
    final entry = _entries[profileId];
    final issue = entry?.hostKeyIssue;
    if (entry == null || issue == null) return;
    final profile = resolveProfile(profileId);
    if (profile == null) {
      throw const SshConnectException('服务器条目不存在');
    }
    // 跳板机场景下 issue.host 可能是跳板机本身，校验目标或任意关联主机即可；
    // 仅在直连且地址变更时拒绝。
    final proxy = SshProxyConfig.fromOptions(profile.options);
    if (proxy.isDirect &&
        (profile.host != issue.host || profile.port != issue.port)) {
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
    _ephemeralProfiles.remove(profileId);
    if (existing == null) return;
    _publish();
    await _disposeEntry(existing);
  }

  /// 断开全部会话（注销或手动全部断开时调用）。
  Future<void> clearAll() async {
    await Future.wait(_entries.keys.toList().map(close));
  }

  Future<({ProfileEntity profile, VaultEntity? vault})?> _resolveJumpTarget(
    String jumpId,
    String workspace,
  ) async {
    final profiles =
        ref.read(profilesProvider).asData?.value ?? const <ProfileEntity>[];
    final jumpProfile = profiles.where((p) => p.id == jumpId).firstOrNull;
    if (jumpProfile == null) return null;
    VaultEntity? vault;
    final vaultId = jumpProfile.vaultId;
    if (jumpProfile.authType == AuthType.vault && vaultId != null) {
      try {
        vault = await ref.read(itemRepositoryProvider).getVault(vaultId);
      } catch (error) {
        debugPrint('[ssh] jump vault unavailable: ${error.runtimeType}');
        throw const SshConnectException('跳板机凭据加载失败，请重试');
      }
      if (!ref.mounted || ref.read(workspaceProvider) != workspace) {
        return null;
      }
    }
    return (profile: jumpProfile, vault: vault);
  }

  Future<void> _create(String profileId) async {
    final profile = resolveProfile(profileId);
    if (profile == null) return; // 页面自会提示「找不到服务器条目」。
    final isEphemeral = _ephemeralProfiles.containsKey(profileId);

    final initWidth = _preferredWidth;
    final initHeight = _preferredHeight;
    final session = SshSession(ref.read(secureStoreProvider));
    final terminal = Terminal(maxLines: 10000)
      ..resize(initWidth, initHeight)
      ..onOutput = session.write;
    final entry = ActiveSession(
      profileId: profileId,
      session: session,
      terminal: terminal,
      ephemeralProfile: isEphemeral ? profile : null,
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
      final workspace = ref.read(workspaceProvider);
      VaultEntity? vault;
      final vaultId = profile.vaultId;
      if (profile.authType == AuthType.vault && vaultId != null) {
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
      final proxy = SshProxyConfig.fromOptions(profile.options);
      await session.connect(
        host: profile.host,
        port: profile.port,
        auth: auth,
        width: initWidth,
        height: initHeight,
        proxy: proxy,
        proxyPassword: profile.proxyPassword,
        profileId: profile.id,
        resolveJumpProfile: (jumpId) => _resolveJumpTarget(jumpId, workspace),
        log: (m) => debugPrint(m),
        onStage: (stage) {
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
      // 仅持久化服务器落库自动识别的系统图标。
      if (!isEphemeral) {
        unawaited(_detectAndApplyIcon(profileId, session));
      }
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

  Future<void> _detectAndApplyIcon(String profileId, SshSession session) async {
    final key = await session.detectIconKey(log: (m) => debugPrint(m));
    if (key == null) return;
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
    unawaited(entry.forwards.closeAll());
    unawaited(session.dispose());
  }

  void _markClosed(String profileId, SshSession session) {
    final entry = _entries[profileId];
    if (entry == null ||
        !identical(entry.session, session) ||
        entry.status == SshSessionStatus.failed) {
      return;
    }
    entry.terminal.write('\r\n\x1b[90m[会话已结束]\x1b[0m\r\n');
    unawaited(entry.forwards.closeAll());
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
    await entry.forwards.closeAll();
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

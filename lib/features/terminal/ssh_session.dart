import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';

import '../../core/models/entities.dart';
import 'os_detect.dart';

/// SSH 连接凭据（从 profile/vault 解出，仅在内存中）。
class SshAuth {
  final String username;
  final String? password;
  final List<SSHIdentity>? identities;

  const SshAuth({required this.username, this.password, this.identities});
}

/// 从 ProfileEntity 与可选的 VaultEntity 解析 SSH 认证材料。
SshAuth resolveSshAuth(ProfileEntity profile, {VaultEntity? vault}) {
  switch (profile.authType) {
    case AuthType.password:
      return SshAuth(
        username: profile.username,
        password: profile.inlineCredential?.password,
      );
    case AuthType.key:
      final pem = profile.inlineCredential?.privateKey;
      if (pem == null || pem.isEmpty) {
        throw const SshConnectException('未配置私钥');
      }
      return SshAuth(
        username: profile.username,
        identities: _identitiesFromPem(pem, profile.inlineCredential?.passphrase),
      );
    case AuthType.vault:
      if (vault == null) throw const SshConnectException('引用的凭据不存在');
      return _authFromVault(profile.username, vault);
    case AuthType.agent:
      throw const SshConnectException('移动端暂不支持 Agent 认证');
    case AuthType.none:
      return SshAuth(username: profile.username);
  }
}

SshAuth _authFromVault(String fallbackUser, VaultEntity vault) {
  final credential = vault.credential;
  switch (vault.type) {
    case VaultType.password:
      return SshAuth(
        username: vault.username.isNotEmpty ? vault.username : fallbackUser,
        password: credential?.password,
      );
    case VaultType.privateKey:
      final pem = credential?.privateKey;
      if (pem == null || pem.isEmpty) throw const SshConnectException('凭据缺少私钥');
      return SshAuth(
        username: vault.username.isNotEmpty ? vault.username : fallbackUser,
        identities: _identitiesFromPem(pem, credential?.passphrase),
      );
  }
}

List<SSHIdentity> _identitiesFromPem(String pem, String? passphrase) {
  try {
    final pairs = SSHKeyPair.fromPem(pem, passphrase);
    return pairs;
  } catch (_) {
    throw const SshConnectException('私钥解析失败（格式或口令不正确）');
  }
}

/// 单个 SSH 终端会话：连接、PTY 尺寸、输出流与输入写入。
class SshSession {
  SSHClient? _client;
  SSHSession? _shell;
  final _output = StreamController<Uint8List>.broadcast();
  final _done = Completer<void>();
  String? _lastFingerprint;
  String? _lastHostKeyType;

  /// 终端输出流。
  Stream<Uint8List> get output => _output.stream;

  /// 会话结束（连接断开或 shell 退出）。
  Future<void> get done => _done.future;

  /// 首次握手记录的 host key 指纹（SHA256）。
  String? get lastFingerprint => _lastFingerprint;

  String? get lastHostKeyType => _lastHostKeyType;

  /// 连接并打开 shell。[onStage] 上报连接阶段（供 UI loading 展示）。
  /// 注意：TCP 建连有 [timeout]，认证与打开 Shell 阶段同样以 [timeout] 兜底，
  /// 否则服务器握手无响应时会永久挂起。
  Future<void> connect({
    required String host,
    required int port,
    required SshAuth auth,
    required int width,
    required int height,
    Duration timeout = const Duration(seconds: 15),
    void Function(String message)? log,
    void Function(String stage)? onStage,
    bool Function(String hostKeyType, String fingerprint)? verifyHostKey,
  }) async {
    try {
      log?.call('[ssh] connecting to $host:$port (auth=${auth.password != null ? "password" : auth.identities != null ? "key" : "none"})');
      onStage?.call('建立连接…');
      final socket = await SSHSocket.connect(host, port, timeout: timeout);
      _client = SSHClient(
        socket,
        username: auth.username,
        printDebug: log == null ? null : (m) => log('[ssh] $m'),
        onPasswordRequest: auth.password == null ? null : () => auth.password,
        identities: auth.identities,
        onVerifyHostKey: (type, fingerprintBytes) async {
          final fingerprint = utf8.decode(fingerprintBytes);
          _lastHostKeyType = type;
          _lastFingerprint = fingerprint;
          if (verifyHostKey == null) return true;
          return verifyHostKey(type, fingerprint);
        },
        keepAliveInterval: const Duration(seconds: 30),
      );
      onStage?.call('认证中…');
      try {
        await _client!.authenticated.timeout(timeout);
      } on TimeoutException {
        log?.call('[ssh] auth timeout');
        throw const SshConnectException('认证超时：服务器握手无响应');
      }
      log?.call('[ssh] authenticated, opening shell');
      onStage?.call('打开 Shell…');
      // 不发送 env 请求：多数 sshd 拒绝非 AcceptEnv 变量并使 shell 打开失败；
      // 终端类型由 pty-req（SSHPtyConfig.type）携带，服务端据此设置 TERM。
      _shell = await _client!
          .shell(pty: SSHPtyConfig(width: width, height: height))
          .timeout(timeout);
      log?.call('[ssh] shell ready, hostkey=$_lastHostKeyType $_lastFingerprint');
      _shell!.stdout.listen(
        _output.add,
        onDone: _finish,
        onError: (_) => _finish(),
      );
      unawaited(_shell!.done.whenComplete(_finish));
    } on SocketException catch (e) {
      log?.call('[ssh] socket error: $e');
      throw SshConnectException('无法连接 $host:$port（${e.message}）');
    } on SSHAuthFailError catch (e) {
      log?.call('[ssh] auth failed: $e');
      throw const SshConnectException('认证失败：用户名、密码或密钥不正确');
    } catch (e) {
      if (e is SshConnectException) rethrow;
      if (e is TimeoutException) {
        log?.call('[ssh] shell timeout');
        throw const SshConnectException('打开 Shell 超时：服务器无响应');
      }
      log?.call('[ssh] connect error: $e');
      throw SshConnectException('连接失败：$e');
    }
  }

  /// 写入终端输入。
  void write(String text) {
    _shell?.stdin.add(utf8.encode(text));
  }

  /// 连接后系统识别：跑探测命令并解析为 `os-xxx` 图标键。
  /// 任何失败（超时/通道异常/解析为空）都静默返回 null，不影响会话。
  Future<String?> detectIconKey({
    Duration timeout = const Duration(seconds: 10),
    void Function(String message)? log,
  }) async {
    final client = _client;
    if (client == null) return null;
    try {
      final output = await client.run(detectInfoCommand).timeout(timeout);
      return parseDetectedIconKey(utf8.decode(output, allowMalformed: true));
    } catch (e) {
      log?.call('[ssh] icon detect failed: $e');
      return null;
    }
  }

  /// 远端窗口尺寸变化。
  void resize(int width, int height) {
    _shell?.resizeTerminal(width, height);
  }

  Future<void> _finish() async {
    if (!_done.isCompleted) _done.complete();
    await dispose();
  }

  Future<void> dispose() async {
    try {
      _shell?.close();
      _client?.close();
    } catch (_) {
      // 关闭失败忽略。
    }
    // 幂等：重连/失败清理路径可能多次 dispose。
    if (!_output.isClosed) await _output.close();
  }
}

class SshConnectException implements Exception {
  final String message;

  const SshConnectException(this.message);

  @override
  String toString() => message;
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';

import '../../core/models/entities.dart';
import '../../core/storage/secure_store.dart';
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
  if (profile.options.trim().isNotEmpty) {
    final Object? options;
    try {
      options = jsonDecode(profile.options);
    } on FormatException {
      throw const SshConnectException('服务器连接选项格式无效');
    }
    if (options is! Map<String, dynamic>) {
      throw const SshConnectException('服务器连接选项格式无效');
    }
    final proxy = options['proxy'];
    if (proxy != null &&
        (proxy is! Map<String, dynamic> || proxy['type'] != 'direct')) {
      throw const SshConnectException('此服务器配置了代理或跳板机，移动端暂仅支持直连');
    }
  }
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
        identities: parseSshPrivateKey(
          pem,
          profile.inlineCredential?.passphrase,
        ),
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
        identities: parseSshPrivateKey(pem, credential?.passphrase),
      );
  }
}

List<SSHIdentity> parseSshPrivateKey(String pem, String? passphrase) {
  try {
    final pairs = SSHKeyPair.fromPem(
      pem.trim(),
      passphrase?.isEmpty == true ? null : passphrase,
    );
    if (pairs.isEmpty) throw const FormatException('Empty private key');
    return pairs;
  } catch (_) {
    throw const SshConnectException('私钥解析失败（格式或口令不正确）');
  }
}

/// 单个 SSH 终端会话：连接、PTY 尺寸、输出流与输入写入。
class SshSession {
  SshSession(this._hostKeys);

  final SecureStore _hostKeys;
  SSHClient? _client;
  SSHSession? _shell;
  ({String host, int port, String username})? _endpoint;
  final _output = StreamController<Uint8List>.broadcast();
  final _done = Completer<void>();
  bool _disposed = false;

  /// 终端输出流。
  Stream<Uint8List> get output => _output.stream;

  /// 会话结束（连接断开或 shell 退出）。
  Future<void> get done => _done.future;

  bool isConnectedTo(String host, int port, String username) =>
      !_disposed &&
      _client?.isClosed == false &&
      _endpoint == (host: host, port: port, username: username);

  static String _hostKeyId(String host, int port) =>
      'ssh.host_key.${base64Url.encode(utf8.encode(jsonEncode([host.trim().toLowerCase(), port])))}';

  Future<void> trustHostKey(SshHostKeyException issue) async {
    final id = _hostKeyId(issue.host, issue.port);
    final stored = await _hostKeys.read(id);
    if (issue.expected != null ||
        (stored != null && stored != issue.fingerprint)) {
      throw const SshConnectException('主机指纹已变更，请核对服务器身份');
    }
    await _hostKeys.write(id, issue.fingerprint);
  }

  /// 连接并打开 shell。[onStage] 上报连接阶段（供 UI loading 展示）。
  /// 注意：TCP 建连有 [timeout]，认证与打开 Shell 阶段同样以 [timeout] 兜底，
  /// 否则服务器握手无响应时会永久挂起。
  Future<void> connect({
    required String host,
    required int port,
    required SshAuth auth,
    required int width,
    required int height,
    bool openShell = true,
    Duration timeout = const Duration(seconds: 15),
    void Function(String message)? log,
    void Function(String stage)? onStage,
  }) async {
    SshConnectException? hostKeyError;
    try {
      log?.call(
        '[ssh] connecting to $host:$port (auth=${auth.password != null
            ? "password"
            : auth.identities != null
            ? "key"
            : "none"})',
      );
      onStage?.call('建立连接…');
      final socket = await SSHSocket.connect(host, port, timeout: timeout);
      if (_disposed) {
        await socket.close();
        return;
      }
      final client = _client = SSHClient(
        socket,
        username: auth.username,
        onPasswordRequest: auth.password == null ? null : () => auth.password,
        identities: auth.identities,
        onVerifyHostKey: (type, fingerprintBytes) async {
          final fingerprint = utf8.decode(fingerprintBytes);
          try {
            final stored = await _hostKeys.read(_hostKeyId(host, port));
            if (_disposed) return false;
            if (stored == fingerprint) return true;
            hostKeyError = SshHostKeyException(
              host,
              port,
              type,
              fingerprint,
              stored,
            );
          } catch (_) {
            hostKeyError = const SshConnectException('无法读取已保存的主机指纹');
          }
          return false;
        },
        keepAliveInterval: const Duration(seconds: 30),
      );
      // 握手错误也由 authenticated 抛出。这里接住 transport 的同一错误，避免重复报告。
      unawaited(
        client.done.then<void>(
          (_) {},
          onError: (Object error) {
            log?.call('[ssh] transport closed: ${error.runtimeType}');
          },
        ),
      );
      onStage?.call('认证中…');
      try {
        await client.authenticated.timeout(timeout);
      } on TimeoutException {
        log?.call('[ssh] auth timeout');
        throw const SshConnectException('认证超时：服务器握手无响应');
      }
      if (_disposed) return;
      _endpoint = (host: host, port: port, username: auth.username);
      if (!openShell) return;
      log?.call('[ssh] authenticated, opening shell');
      onStage?.call('打开 Shell…');
      // 不发送 env 请求：多数 sshd 拒绝非 AcceptEnv 变量并使 shell 打开失败；
      // 终端类型由 pty-req（SSHPtyConfig.type）携带，服务端据此设置 TERM。
      final shell = await client
          .shell(
            pty: SSHPtyConfig(width: width, height: height),
          )
          .timeout(timeout);
      if (_disposed) {
        shell.close();
        return;
      }
      _shell = shell;
      shell.stdout.listen(
        _output.add,
        onDone: _finish,
        onError: (_) => _finish(),
      );
      unawaited(
        shell.done.then((_) => _finish(), onError: (Object _) => _finish()),
      );
    } on SocketException catch (e) {
      log?.call('[ssh] socket error: $e');
      throw SshConnectException('无法连接 $host:$port（${e.message}）');
    } on SSHAuthFailError catch (e) {
      log?.call('[ssh] auth failed: $e');
      throw const SshConnectException('认证失败：用户名、密码或密钥不正确');
    } catch (e) {
      if (hostKeyError != null) throw hostKeyError!;
      if (e is SshConnectException) rethrow;
      if (e is TimeoutException) {
        log?.call('[ssh] shell timeout');
        throw const SshConnectException('打开 Shell 超时：服务器无响应');
      }
      log?.call('[ssh] connect error: $e');
      throw SshConnectException('连接失败：$e');
    }
  }

  Future<SftpClient> openSftp() async {
    final client = _client;
    if (_disposed || client == null) {
      throw const SshConnectException('SSH 连接已断开');
    }
    return client.sftp();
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
    if (_disposed) return;
    _disposed = true;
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

class SshHostKeyException extends SshConnectException {
  final String host;
  final int port;
  final String type;
  final String fingerprint;
  final String? expected;

  SshHostKeyException(
    this.host,
    this.port,
    this.type,
    this.fingerprint,
    this.expected,
  ) : super(expected == null ? '请核对服务器的主机指纹' : '主机指纹已变更，连接已暂停');
}

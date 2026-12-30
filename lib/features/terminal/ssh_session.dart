import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';

import '../../core/models/entities.dart';
import '../../core/storage/secure_store.dart';
import 'os_detect.dart';
import 'ssh_proxy.dart';

/// 解析跳板机 profile 及其引用凭据的回调。
typedef JumpProfileResolver =
    Future<({ProfileEntity profile, VaultEntity? vault})?> Function(
      String profileId,
    );

/// SSH 连接凭据（从 profile/vault 解出，仅在内存中）。
class SshAuth {
  final String username;
  final String? password;
  final List<SSHIdentity>? identities;

  const SshAuth({required this.username, this.password, this.identities});
}

/// 从 ProfileEntity 与可选的 VaultEntity 解析 SSH 认证材料并校验代理配置。
SshAuth resolveSshAuth(ProfileEntity profile, {VaultEntity? vault}) {
  // 校验 options / proxy 结构；合法的 direct / jump / socks5 / http 均放行。
  SshProxyConfig.fromOptions(profile.options).validate();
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

/// 单个 SSH 终端会话：支持直连、跳板机（可多跳）、SOCKS5 与 HTTP 代理，
/// 以及 PTY 尺寸、输出流、SFTP、端口转发客户端访问。
class SshSession {
  SshSession(this._hostKeys);

  static const int _maxJumpDepth = 5;

  final SecureStore _hostKeys;
  SSHClient? _client;
  SSHSession? _shell;
  final List<SSHClient> _jumpClients = [];
  ({String host, int port, String username})? _endpoint;
  final _output = StreamController<Uint8List>.broadcast();
  final _done = Completer<void>();
  bool _disposed = false;

  /// 终端输出流。
  Stream<Uint8List> get output => _output.stream;

  /// 会话结束（连接断开或 shell 退出）。
  Future<void> get done => _done.future;

  /// 暴露已建立的底层 SSHClient（供端口转发使用）。
  SSHClient? get client => _disposed ? null : _client;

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

  /// 连接并打开 shell；支持直连 / 跳板机 / SOCKS5 / HTTP 代理。
  Future<void> connect({
    required String host,
    required int port,
    required SshAuth auth,
    required int width,
    required int height,
    SshProxyConfig proxy = const SshProxyConfig(),
    String? proxyPassword,
    String? profileId,
    JumpProfileResolver? resolveJumpProfile,
    bool openShell = true,
    Duration timeout = const Duration(seconds: 15),
    void Function(String message)? log,
    void Function(String stage)? onStage,
  }) async {
    try {
      log?.call(
        '[ssh] connecting to $host:$port (proxy=${proxy.type.wire}, auth=${auth.password != null
            ? "password"
            : auth.identities != null
            ? "key"
            : "none"})',
      );
      final socket = await _openSocket(
        host: host,
        port: port,
        proxy: proxy,
        proxyPassword: proxyPassword,
        visited: {if (profileId != null && profileId.isNotEmpty) profileId},
        resolveJumpProfile: resolveJumpProfile,
        timeout: timeout,
        log: log,
        onStage: onStage,
      );
      if (_disposed) {
        await socket.close();
        return;
      }
      final client = _client = await _authenticateClient(
        socket: socket,
        host: host,
        port: port,
        auth: auth,
        timeout: timeout,
        log: log,
        onStage: onStage,
      );
      if (_disposed) {
        client.close();
        return;
      }
      _endpoint = (host: host, port: port, username: auth.username);
      if (!openShell) return;
      log?.call('[ssh] authenticated, opening shell');
      onStage?.call('打开 Shell…');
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
      if (e is SshConnectException) rethrow;
      if (e is TimeoutException) {
        log?.call('[ssh] shell timeout');
        throw const SshConnectException('打开 Shell 超时：服务器无响应');
      }
      log?.call('[ssh] connect error: $e');
      throw SshConnectException('连接失败：$e');
    }
  }

  Future<SSHSocket> _openSocket({
    required String host,
    required int port,
    required SshProxyConfig proxy,
    required String? proxyPassword,
    required Set<String> visited,
    required JumpProfileResolver? resolveJumpProfile,
    required Duration timeout,
    void Function(String message)? log,
    void Function(String stage)? onStage,
  }) async {
    proxy.validate();
    switch (proxy.type) {
      case SshProxyType.direct:
        onStage?.call('建立连接…');
        return SSHSocket.connect(host, port, timeout: timeout);
      case SshProxyType.socks5:
        onStage?.call('连接 SOCKS5 代理…');
        return connectSocks5Proxy(
          proxyHost: proxy.host,
          proxyPort: proxy.port,
          targetHost: host,
          targetPort: port,
          username: proxy.username,
          password: proxyPassword,
          timeout: timeout,
        );
      case SshProxyType.http:
        onStage?.call('连接 HTTP 代理…');
        return connectHttpProxy(
          proxyHost: proxy.host,
          proxyPort: proxy.port,
          targetHost: host,
          targetPort: port,
          username: proxy.username,
          password: proxyPassword,
          timeout: timeout,
        );
      case SshProxyType.jump:
        final jumpId = proxy.jumpProfileId!;
        if (visited.contains(jumpId)) {
          throw const SshConnectException('跳板机配置存在循环引用，请检查代理链');
        }
        if (visited.length > _maxJumpDepth) {
          throw const SshConnectException('跳板机层级超过上限（最多 5 跳）');
        }
        if (resolveJumpProfile == null) {
          throw const SshConnectException('无法加载跳板机配置');
        }
        final resolved = await resolveJumpProfile(jumpId);
        if (resolved == null) {
          throw const SshConnectException('引用的跳板机服务器不存在');
        }
        final jumpProfile = resolved.profile;
        final jumpAuth = resolveSshAuth(jumpProfile, vault: resolved.vault);
        final jumpProxy = SshProxyConfig.fromOptions(jumpProfile.options);
        final jumpLabel = jumpProfile.name.isEmpty
            ? jumpProfile.host
            : jumpProfile.name;
        onStage?.call('连接跳板机 $jumpLabel…');
        final jumpSocket = await _openSocket(
          host: jumpProfile.host,
          port: jumpProfile.port,
          proxy: jumpProxy,
          proxyPassword: jumpProfile.proxyPassword,
          visited: {...visited, jumpId},
          resolveJumpProfile: resolveJumpProfile,
          timeout: timeout,
          log: log,
          onStage: onStage,
        );
        if (_disposed) {
          await jumpSocket.close();
          throw const SshConnectException('连接已取消');
        }
        final jumpClient = await _authenticateClient(
          socket: jumpSocket,
          host: jumpProfile.host,
          port: jumpProfile.port,
          auth: jumpAuth,
          timeout: timeout,
          log: log,
          onStage: (s) => onStage?.call('跳板机 $jumpLabel：$s'),
        );
        _jumpClients.add(jumpClient);
        onStage?.call('经由 $jumpLabel 转发至目标主机…');
        return jumpClient.forwardLocal(host, port).timeout(timeout);
    }
  }

  Future<SSHClient> _authenticateClient({
    required SSHSocket socket,
    required String host,
    required int port,
    required SshAuth auth,
    required Duration timeout,
    void Function(String message)? log,
    void Function(String stage)? onStage,
  }) async {
    SshConnectException? hostKeyError;
    final client = SSHClient(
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
      return client;
    } on TimeoutException {
      client.close();
      log?.call('[ssh] auth timeout');
      throw const SshConnectException('认证超时：服务器握手无响应');
    } catch (e) {
      client.close();
      if (hostKeyError != null) throw hostKeyError!;
      rethrow;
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
      for (final jump in _jumpClients.reversed) {
        jump.close();
      }
      _jumpClients.clear();
    } catch (_) {
      // 关闭失败忽略。
    }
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

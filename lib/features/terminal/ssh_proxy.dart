import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';

import 'ssh_session.dart';

/// 代理/跳板连接类型（与桌面端 `options.proxy.type` 逐字对齐）。
enum SshProxyType {
  direct('direct', '直连'),
  jump('jump', '跳板机'),
  socks5('socks5', 'SOCKS5 代理'),
  http('http', 'HTTP 代理');

  const SshProxyType(this.wire, this.label);

  final String wire;
  final String label;

  static SshProxyType fromWire(String? value) => switch (value) {
    'jump' => SshProxyType.jump,
    'socks5' => SshProxyType.socks5,
    'http' => SshProxyType.http,
    _ => SshProxyType.direct,
  };
}

/// 桌面端兼容的代理/跳板配置（存于 `ProfileEntity.options` 的 `proxy` 键）。
class SshProxyConfig {
  const SshProxyConfig({
    this.type = SshProxyType.direct,
    this.jumpProfileId,
    this.host = '',
    this.port = 1080,
    this.username = '',
  });

  final SshProxyType type;
  final String? jumpProfileId;
  final String host;
  final int port;
  final String username;

  bool get isDirect => type == SshProxyType.direct;

  /// 从 `profile.options` JSON 字符串解析代理配置。
  factory SshProxyConfig.fromOptions(String optionsJson) {
    if (optionsJson.trim().isEmpty) return const SshProxyConfig();
    final Object? decoded;
    try {
      decoded = jsonDecode(optionsJson);
    } on FormatException {
      throw const SshConnectException('服务器连接选项格式无效');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const SshConnectException('服务器连接选项格式无效');
    }
    final raw = decoded['proxy'];
    if (raw == null) return const SshProxyConfig();
    if (raw is! Map<String, dynamic>) {
      throw const SshConnectException('服务器代理配置格式无效');
    }
    final type = SshProxyType.fromWire(raw['type'] as String?);
    if (type == SshProxyType.direct) return const SshProxyConfig();
    return SshProxyConfig(
      type: type,
      jumpProfileId: raw['jump_profile_id'] as String?,
      host: (raw['host'] as String? ?? '').trim(),
      port:
          (raw['port'] as num?)?.toInt() ??
          (type == SshProxyType.http ? 8080 : 1080),
      username: (raw['username'] as String? ?? '').trim(),
    );
  }

  /// 合并回 `options` JSON，保留桌面端其他未知字段。
  String mergeIntoOptions(String existingOptionsJson) {
    Map<String, dynamic> map = {};
    if (existingOptionsJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(existingOptionsJson);
        if (decoded is Map<String, dynamic>) {
          map = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {
        map = {};
      }
    }
    if (isDirect) {
      map.remove('proxy');
    } else if (type == SshProxyType.jump) {
      map['proxy'] = {'jump_profile_id': jumpProfileId ?? '', 'type': 'jump'};
    } else {
      map['proxy'] = {
        'host': host.trim(),
        'port': port,
        'type': type.wire,
        if (username.trim().isNotEmpty) 'username': username.trim(),
      };
    }
    return map.isEmpty ? '' : jsonEncode(map);
  }

  void validate() {
    switch (type) {
      case SshProxyType.direct:
        return;
      case SshProxyType.jump:
        if (jumpProfileId == null || jumpProfileId!.trim().isEmpty) {
          throw const SshConnectException('未选择跳板机服务器');
        }
      case SshProxyType.socks5:
      case SshProxyType.http:
        if (host.trim().isEmpty) {
          throw const SshConnectException('代理服务器地址不能为空');
        }
        if (port < 1 || port > 65535) {
          throw const SshConnectException('代理端口必须在 1–65535 之间');
        }
    }
  }
}

/// 通过 SOCKS5 代理（RFC 1928 / RFC 1929）建立到目标主机的 SSHSocket。
Future<SSHSocket> connectSocks5Proxy({
  required String proxyHost,
  required int proxyPort,
  required String targetHost,
  required int targetPort,
  String? username,
  String? password,
  Duration timeout = const Duration(seconds: 15),
}) async {
  final socket = await Socket.connect(proxyHost, proxyPort, timeout: timeout);
  final reader = _SocketReader(socket);
  try {
    final hasAuth = username != null && username.isNotEmpty;
    // 1. 握手：支持无认证 (0x00) 与用户名/密码 (0x02)。
    socket.add(hasAuth ? [0x05, 0x02, 0x00, 0x02] : [0x05, 0x01, 0x00]);
    await socket.flush();

    final methodReply = await reader.readExact(2, timeout: timeout);
    if (methodReply[0] != 0x05) {
      throw const SshConnectException('SOCKS5 代理握手协议版本无效');
    }
    final method = methodReply[1];
    if (method == 0xFF) {
      throw const SshConnectException('SOCKS5 代理拒绝认证方式');
    }
    if (method == 0x02) {
      final uBytes = utf8.encode(username ?? '');
      final pBytes = utf8.encode(password ?? '');
      if (uBytes.length > 255 || pBytes.length > 255) {
        throw const SshConnectException('SOCKS5 代理凭据过长');
      }
      socket.add([0x01, uBytes.length, ...uBytes, pBytes.length, ...pBytes]);
      await socket.flush();
      final authReply = await reader.readExact(2, timeout: timeout);
      if (authReply[1] != 0x00) {
        throw const SshConnectException('SOCKS5 代理认证失败，请检查用户名或密码');
      }
    } else if (method != 0x00) {
      throw SshConnectException(
        'SOCKS5 代理返回不支持的认证方式 (0x${method.toRadixString(16)})',
      );
    }

    // 2. CONNECT 请求。
    final addrBytes = _encodeSocks5Target(targetHost);
    socket.add([
      0x05,
      0x01, // CONNECT
      0x00, // RSV
      ...addrBytes,
      (targetPort >> 8) & 0xFF,
      targetPort & 0xFF,
    ]);
    await socket.flush();

    final header = await reader.readExact(4, timeout: timeout);
    if (header[0] != 0x05) {
      throw const SshConnectException('SOCKS5 代理响应无效');
    }
    if (header[1] != 0x00) {
      throw SshConnectException('SOCKS5 代理无法连接到目标主机（错误码 ${header[1]}）');
    }
    // 消费绑定地址与端口。
    final atyp = header[3];
    if (atyp == 0x01) {
      await reader.readExact(4 + 2, timeout: timeout);
    } else if (atyp == 0x03) {
      final len = (await reader.readExact(1, timeout: timeout))[0];
      await reader.readExact(len + 2, timeout: timeout);
    } else if (atyp == 0x04) {
      await reader.readExact(16 + 2, timeout: timeout);
    } else {
      throw const SshConnectException('SOCKS5 代理返回未知地址类型');
    }
    return reader.intoSshSocket();
  } catch (e) {
    reader.abort();
    if (e is SshConnectException) rethrow;
    if (e is TimeoutException) {
      throw const SshConnectException('SOCKS5 代理连接超时');
    }
    throw SshConnectException('SOCKS5 代理连接失败：$e');
  }
}

List<int> _encodeSocks5Target(String host) {
  final ip = InternetAddress.tryParse(host);
  if (ip != null && ip.type == InternetAddressType.IPv4) {
    return [0x01, ...ip.rawAddress];
  }
  if (ip != null && ip.type == InternetAddressType.IPv6) {
    return [0x04, ...ip.rawAddress];
  }
  final domain = utf8.encode(host);
  if (domain.length > 255) {
    throw const SshConnectException('目标主机域名过长');
  }
  return [0x03, domain.length, ...domain];
}

/// 通过 HTTP CONNECT 隧道建立到目标主机的 SSHSocket。
Future<SSHSocket> connectHttpProxy({
  required String proxyHost,
  required int proxyPort,
  required String targetHost,
  required int targetPort,
  String? username,
  String? password,
  Duration timeout = const Duration(seconds: 15),
}) async {
  final socket = await Socket.connect(proxyHost, proxyPort, timeout: timeout);
  final reader = _SocketReader(socket);
  try {
    final authority = targetHost.contains(':')
        ? '[$targetHost]:$targetPort'
        : '$targetHost:$targetPort';
    final buf = StringBuffer()
      ..write('CONNECT $authority HTTP/1.1\r\n')
      ..write('Host: $authority\r\n');
    if (username != null && username.isNotEmpty) {
      final token = base64Encode(utf8.encode('$username:${password ?? ''}'));
      buf.write('Proxy-Authorization: Basic $token\r\n');
    }
    buf.write('\r\n');
    socket.add(utf8.encode(buf.toString()));
    await socket.flush();

    final headBytes = await reader.readUntilCrLfCrLf(timeout: timeout);
    final headText = latin1.decode(headBytes);
    final firstLine = headText.split('\r\n').first;
    final parts = firstLine.split(' ');
    final status = parts.length >= 2 ? int.tryParse(parts[1]) : null;
    if (status == null) {
      throw const SshConnectException('HTTP 代理返回了无效响应');
    }
    if (status == 407) {
      throw const SshConnectException('HTTP 代理认证失败，请检查用户名或密码');
    }
    if (status < 200 || status >= 300) {
      throw SshConnectException('HTTP 代理拒绝连接（状态码 $status）');
    }
    return reader.intoSshSocket();
  } catch (e) {
    reader.abort();
    if (e is SshConnectException) rethrow;
    if (e is TimeoutException) {
      throw const SshConnectException('HTTP 代理连接超时');
    }
    throw SshConnectException('HTTP 代理连接失败：$e');
  }
}

/// 握手期按字节读取器；握手完成后将剩余缓冲字节无缝转为 [SSHSocket]。
class _SocketReader {
  _SocketReader(this._socket) {
    _sub = _socket.listen(
      (chunk) {
        if (_downstream != null) {
          _downstream!.add(chunk);
          return;
        }
        _buffer.addAll(chunk);
        _notifyWaiter();
      },
      onError: (Object err, StackTrace st) {
        if (_downstream != null) {
          _downstream!.addError(err, st);
          return;
        }
        _error = err;
        _notifyWaiter();
      },
      onDone: () {
        _closed = true;
        if (_downstream != null) {
          _downstream!.close();
          return;
        }
        _notifyWaiter();
      },
      cancelOnError: false,
    );
  }

  final Socket _socket;
  late final StreamSubscription<Uint8List> _sub;
  final List<int> _buffer = [];
  Completer<void>? _waiter;
  StreamController<Uint8List>? _downstream;
  Object? _error;
  bool _closed = false;

  void _notifyWaiter() {
    final w = _waiter;
    if (w != null && !w.isCompleted) w.complete();
  }

  Future<void> _waitMore(Duration timeout) async {
    if (_error != null) throw _error!;
    if (_closed) throw const SshConnectException('代理连接在握手期间意外断开');
    _waiter = Completer<void>();
    await _waiter!.future.timeout(timeout);
    if (_error != null) throw _error!;
  }

  Future<Uint8List> readExact(int count, {required Duration timeout}) async {
    final deadline = DateTime.now().add(timeout);
    while (_buffer.length < count) {
      final remaining = deadline.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        throw TimeoutException('Proxy handshake timed out');
      }
      await _waitMore(remaining);
    }
    final out = Uint8List.fromList(_buffer.sublist(0, count));
    _buffer.removeRange(0, count);
    return out;
  }

  Future<Uint8List> readUntilCrLfCrLf({
    required Duration timeout,
    int maxBytes = 16384,
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (true) {
      for (var i = 0; i <= _buffer.length - 4; i++) {
        if (_buffer[i] == 13 &&
            _buffer[i + 1] == 10 &&
            _buffer[i + 2] == 13 &&
            _buffer[i + 3] == 10) {
          final end = i + 4;
          final out = Uint8List.fromList(_buffer.sublist(0, end));
          _buffer.removeRange(0, end);
          return out;
        }
      }
      if (_buffer.length > maxBytes) {
        throw const SshConnectException('HTTP 代理响应头过大');
      }
      final remaining = deadline.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        throw TimeoutException('HTTP proxy handshake timed out');
      }
      await _waitMore(remaining);
    }
  }

  SSHSocket intoSshSocket() {
    final controller = StreamController<Uint8List>();
    _downstream = controller;
    if (_buffer.isNotEmpty) {
      controller.add(Uint8List.fromList(_buffer));
      _buffer.clear();
    }
    if (_error != null) {
      controller.addError(_error!);
    }
    if (_closed) {
      controller.close();
    }
    return _ProxiedSshSocket(_socket, controller.stream, _sub);
  }

  void abort() {
    unawaited(_sub.cancel());
    _socket.destroy();
  }
}

class _ProxiedSshSocket implements SSHSocket {
  _ProxiedSshSocket(this._socket, this.stream, this._sub);

  final Socket _socket;
  final StreamSubscription<Uint8List> _sub;

  @override
  final Stream<Uint8List> stream;

  @override
  StreamSink<List<int>> get sink => _socket;

  @override
  Future<void> get done => _socket.done;

  @override
  Future<void> close() async {
    await _socket.close();
    await _sub.cancel();
  }

  @override
  void destroy() {
    _socket.destroy();
    unawaited(_sub.cancel());
  }

  @override
  Future<void> flush() => _socket.flush();
}

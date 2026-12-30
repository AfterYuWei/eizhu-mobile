import 'dart:async';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart';

enum PortForwardDirection {
  local('本地转发 (-L)', '将本机端口映射至远端内网地址'),
  remote('远端转发 (-R)', '将远端端口映射至本机或局域网地址');

  const PortForwardDirection(this.label, this.desc);

  final String label;
  final String desc;
}

/// 一条运行中的 SSH 端口转发隧道（本地 -L 或远端 -R）。
class PortForwardTunnel {
  PortForwardTunnel._({
    required this.id,
    required this.direction,
    required this.bindHost,
    required this.bindPort,
    required this.targetHost,
    required this.targetPort,
    required Future<void> Function() onClose,
  }) : _closeAction = onClose;

  final String id;
  final PortForwardDirection direction;
  final String bindHost;
  final int bindPort;
  final String targetHost;
  final int targetPort;
  final Future<void> Function() _closeAction;

  int activeConnections = 0;
  bool _closed = false;

  bool get isClosed => _closed;

  String get summary => direction == PortForwardDirection.local
      ? '$bindHost:$bindPort → $targetHost:$targetPort'
      : '远端 :$bindPort → $targetHost:$targetPort';

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _closeAction();
  }

  /// 启动本地端口转发 (-L)：监听本机 [bindHost]:[localPort]，
  /// 每条入站 TCP 连接经由 [client.forwardLocal] 转发至 [remoteHost]:[remotePort]。
  static Future<PortForwardTunnel> startLocal({
    required SSHClient client,
    String bindHost = '127.0.0.1',
    required int localPort,
    required String remoteHost,
    required int remotePort,
    VoidCallback? onActivityChanged,
  }) async {
    final server = await ServerSocket.bind(bindHost, localPort);
    late final PortForwardTunnel tunnel;
    final sockets = <Socket>{};
    final sub = server.listen(
      (socket) {
        sockets.add(socket);
        tunnel.activeConnections++;
        onActivityChanged?.call();
        unawaited(() async {
          SSHForwardChannel? channel;
          try {
            channel = await client.forwardLocal(remoteHost, remotePort);
            await Future.wait([
              socket.cast<List<int>>().pipe(channel.sink),
              channel.stream.cast<List<int>>().pipe(socket),
            ]);
          } catch (error) {
            debugPrint('[forward -L] pipe closed: ${error.runtimeType}');
          } finally {
            sockets.remove(socket);
            tunnel.activeConnections = (tunnel.activeConnections - 1).clamp(
              0,
              999999,
            );
            onActivityChanged?.call();
            try {
              socket.destroy();
            } catch (_) {}
            try {
              await channel?.close();
            } catch (_) {}
          }
        }());
      },
      onError: (Object err) {
        debugPrint('[forward -L] server error: $err');
      },
    );
    tunnel = PortForwardTunnel._(
      id: 'L-${DateTime.now().microsecondsSinceEpoch}',
      direction: PortForwardDirection.local,
      bindHost: bindHost,
      bindPort: server.port,
      targetHost: remoteHost,
      targetPort: remotePort,
      onClose: () async {
        await sub.cancel();
        await server.close();
        for (final s in sockets.toList()) {
          try {
            s.destroy();
          } catch (_) {}
        }
        sockets.clear();
      },
    );
    return tunnel;
  }

  /// 启动远端端口转发 (-R)：在远端监听 [remoteBindHost]:[remotePort]，
  /// 入站连接经由 SSH 隧道转发至本机侧 [localHost]:[localPort]。
  static Future<PortForwardTunnel> startRemote({
    required SSHClient client,
    String remoteBindHost = '127.0.0.1',
    required int remotePort,
    required String localHost,
    required int localPort,
    VoidCallback? onActivityChanged,
  }) async {
    final forward = await client.forwardRemote(
      host: remoteBindHost,
      port: remotePort,
    );
    if (forward == null) {
      throw StateError('远端服务器拒绝了端口转发请求（请检查 sshd AllowTcpForwarding 配置）');
    }
    late final PortForwardTunnel tunnel;
    final sub = forward.connections.listen(
      (channel) {
        tunnel.activeConnections++;
        onActivityChanged?.call();
        unawaited(() async {
          Socket? socket;
          try {
            socket = await Socket.connect(
              localHost,
              localPort,
              timeout: const Duration(seconds: 10),
            );
            await Future.wait([
              channel.stream.cast<List<int>>().pipe(socket),
              socket.cast<List<int>>().pipe(channel.sink),
            ]);
          } catch (error) {
            debugPrint('[forward -R] pipe closed: ${error.runtimeType}');
          } finally {
            tunnel.activeConnections = (tunnel.activeConnections - 1).clamp(
              0,
              999999,
            );
            onActivityChanged?.call();
            try {
              socket?.destroy();
            } catch (_) {}
            try {
              await channel.close();
            } catch (_) {}
          }
        }());
      },
      onError: (Object err) {
        debugPrint('[forward -R] error: $err');
      },
    );
    tunnel = PortForwardTunnel._(
      id: 'R-${DateTime.now().microsecondsSinceEpoch}',
      direction: PortForwardDirection.remote,
      bindHost: remoteBindHost,
      bindPort: forward.port,
      targetHost: localHost,
      targetPort: localPort,
      onClose: () async {
        await sub.cancel();
        try {
          await client.cancelForwardRemote(forward);
        } catch (_) {}
      },
    );
    return tunnel;
  }
}

/// 单个 SSH 会话挂载的端口转发管理器。
class PortForwardManager extends ChangeNotifier {
  final List<PortForwardTunnel> _tunnels = [];

  List<PortForwardTunnel> get tunnels => List.unmodifiable(_tunnels);

  Future<PortForwardTunnel> addLocal({
    required SSHClient client,
    String bindHost = '127.0.0.1',
    required int localPort,
    required String remoteHost,
    required int remotePort,
  }) async {
    final tunnel = await PortForwardTunnel.startLocal(
      client: client,
      bindHost: bindHost,
      localPort: localPort,
      remoteHost: remoteHost,
      remotePort: remotePort,
      onActivityChanged: notifyListeners,
    );
    _tunnels.add(tunnel);
    notifyListeners();
    return tunnel;
  }

  Future<PortForwardTunnel> addRemote({
    required SSHClient client,
    String remoteBindHost = '127.0.0.1',
    required int remotePort,
    required String localHost,
    required int localPort,
  }) async {
    final tunnel = await PortForwardTunnel.startRemote(
      client: client,
      remoteBindHost: remoteBindHost,
      remotePort: remotePort,
      localHost: localHost,
      localPort: localPort,
      onActivityChanged: notifyListeners,
    );
    _tunnels.add(tunnel);
    notifyListeners();
    return tunnel;
  }

  Future<void> remove(String id) async {
    final index = _tunnels.indexWhere((t) => t.id == id);
    if (index < 0) return;
    final removed = _tunnels.removeAt(index);
    notifyListeners();
    await removed.close();
  }

  Future<void> closeAll() async {
    final copy = _tunnels.toList();
    _tunnels.clear();
    notifyListeners();
    for (final t in copy) {
      await t.close();
    }
  }
}

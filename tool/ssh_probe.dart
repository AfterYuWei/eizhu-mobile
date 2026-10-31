// SSH 探针：与 App 相同的 dartssh2 连接路径，用于在 Mac 上隔离问题（库 vs 设备 vs 网络）。
//
// 用法：
//   dart run tool/ssh_probe.dart <host> <port> <user> <password>
//   dart run tool/ssh_probe.dart <host> <port> <user> --key <pem路径> [passphrase]
//
// 输出完整的握手/认证日志，最后打印 banner（前几行）以证明 shell 可用。
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';

Future<void> main(List<String> args) async {
  if (args.length < 4) {
    stderr.writeln('用法: dart run tool/ssh_probe.dart <host> <port> <user> <password>');
    stderr.writeln('      dart run tool/ssh_probe.dart <host> <port> <user> --key <pem路径> [passphrase]');
    exit(2);
  }
  final host = args[0];
  final port = int.tryParse(args[1]) ?? 22;
  final username = args[2];

  List<SSHIdentity>? identities;
  String? password;
  if (args[3] == '--key') {
    final pem = File(args[4]).readAsStringSync();
    final passphrase = args.length > 5 ? args[5] : null;
    identities = SSHKeyPair.fromPem(pem, passphrase);
  } else {
    password = args[3];
  }

  SSHClient? client;
  try {
    stdout.writeln('[probe] TCP connecting $host:$port …');
    final socket = await SSHSocket.connect(host, port, timeout: const Duration(seconds: 15));
    stdout.writeln('[probe] TCP connected');
    client = SSHClient(
      socket,
      username: username,
      onPasswordRequest: password == null ? null : () => password,
      identities: identities,
      printDebug: (m) => stdout.writeln('[ssh] $m'),
      keepAliveInterval: const Duration(seconds: 30),
    );
    stdout.writeln('[probe] waiting for authentication …');
    await client.authenticated;
    stdout.writeln('[probe] AUTHENTICATED ✓');
    final shell = await client.shell(
      pty: const SSHPtyConfig(width: 120, height: 40),
      environment: const {'TERM': 'xterm-256color'},
    );
    stdout.writeln('[probe] shell opened ✓ (hostkey banner below)');
    final buffer = <String>[];
    final sub = shell.stdout.listen(
      (data) {
        final text = utf8.decode(data, allowMalformed: true);
        stdout.write(text);
        buffer.add(text);
      },
      onDone: () {},
    );
    shell.stdin.add(utf8.encode('echo EIZHU_PROBE_OK && uname -a\r'));
    await Future<void>.delayed(const Duration(seconds: 4));
    final ok = buffer.join().contains('EIZHU_PROBE_OK');
    await sub.cancel();
    stdout.writeln();
    stdout.writeln(ok ? '[probe] SHELL COMMAND OK ✓✓' : '[probe] shell opened but no command output');
    shell.close();
  } catch (e, st) {
    stderr.writeln('[probe] FAILED: $e');
    stderr.writeln('$st');
    exitCode = 1;
  } finally {
    client?.close();
    await client?.done;
  }
  client?.close();
  exit(0);
}

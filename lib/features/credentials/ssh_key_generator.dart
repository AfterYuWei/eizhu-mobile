import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography_plus/cryptography_plus.dart';

/// 本地生成的 OpenSSH Ed25519 密钥对。
class GeneratedSshKeyPair {
  const GeneratedSshKeyPair({
    required this.privateKeyPem,
    required this.publicKey,
    required this.fingerprint,
  });

  final String privateKeyPem;
  final String publicKey;
  final String fingerprint;
}

/// 使用 `cryptography_plus` 生成标准 OpenSSH `openssh-key-v1` Ed25519 密钥对。
class SshKeyGenerator {
  static Future<GeneratedSshKeyPair> generateEd25519({
    String comment = 'eizhu-mobile',
  }) async {
    final algorithm = Ed25519();
    final keyPair = await algorithm.newKeyPair();
    final seed = Uint8List.fromList(await keyPair.extractPrivateKeyBytes());
    final pubKey = await keyPair.extractPublicKey();
    final pubBytes = Uint8List.fromList(pubKey.bytes);

    final pubBlob = _encodePublicBlob(pubBytes);
    final pubB64 = base64Encode(pubBlob);
    final publicKeyLine = comment.trim().isEmpty
        ? 'ssh-ed25519 $pubB64'
        : 'ssh-ed25519 $pubB64 ${comment.trim()}';

    final digest = crypto.sha256.convert(pubBlob).bytes;
    final fingerprint = 'SHA256:${base64Encode(digest).replaceAll('=', '')}';

    final checkInt = Random.secure().nextInt(0x7FFFFFFF);
    final privateSection = BytesBuilder(copy: false)
      ..add(_u32(checkInt))
      ..add(_u32(checkInt))
      ..add(_sshString('ssh-ed25519'))
      ..add(_sshBytes(pubBytes))
      ..add(_sshBytes(Uint8List.fromList([...seed, ...pubBytes])))
      ..add(_sshString(comment.trim()));

    // OpenSSH 块对齐：cipher=none 时 blockSize=8，依次填 1, 2, 3...
    var pad = 1;
    while (privateSection.length % 8 != 0) {
      privateSection.addByte(pad++);
    }

    final payload = BytesBuilder(copy: false)
      ..add(ascii.encode('openssh-key-v1'))
      ..addByte(0)
      ..add(_sshString('none'))
      ..add(_sshString('none'))
      ..add(_sshString(''))
      ..add(_u32(1))
      ..add(_sshBytes(pubBlob))
      ..add(_sshBytes(privateSection.toBytes()));

    final pem = _wrapPem('OPENSSH PRIVATE KEY', payload.toBytes());
    return GeneratedSshKeyPair(
      privateKeyPem: pem,
      publicKey: publicKeyLine,
      fingerprint: fingerprint,
    );
  }

  static Uint8List _encodePublicBlob(Uint8List pubBytes) {
    final builder = BytesBuilder(copy: false)
      ..add(_sshString('ssh-ed25519'))
      ..add(_sshBytes(pubBytes));
    return builder.toBytes();
  }

  static Uint8List _u32(int value) {
    final b = ByteData(4)..setUint32(0, value, Endian.big);
    return b.buffer.asUint8List();
  }

  static Uint8List _sshString(String value) =>
      _sshBytes(Uint8List.fromList(utf8.encode(value)));

  static Uint8List _sshBytes(Uint8List data) {
    final builder = BytesBuilder(copy: false)
      ..add(_u32(data.length))
      ..add(data);
    return builder.toBytes();
  }

  static String _wrapPem(String label, Uint8List bytes) {
    final encoded = base64Encode(bytes);
    final lines = <String>['-----BEGIN $label-----'];
    for (var i = 0; i < encoded.length; i += 70) {
      final end = (i + 70 > encoded.length) ? encoded.length : i + 70;
      lines.add(encoded.substring(i, end));
    }
    lines.add('-----END $label-----');
    return '${lines.join('\n')}\n';
  }
}

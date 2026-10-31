import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography_plus/cryptography_plus.dart';
import 'package:cryptography_plus/dart.dart';

/// 主密码 Argon2id 派生（master-v1 协议固定参数，见 API.md §4.1）。
class MasterKdf {
  static const int version = 19; // 0x13
  static const int memoryKib = 65536;
  static const int timeCost = 3;
  static const int parallelism = 2;
  static const int hashLength = 32;

  static final Argon2id _argon2 = DartArgon2id(
    parallelism: parallelism,
    memory: memoryKib,
    iterations: timeCost,
    hashLength: hashLength,
  );

  /// 对主密码 UTF-8 字节执行 Argon2id，返回 32 字节 root。
  static Future<Uint8List> deriveRoot({
    required String password,
    required Uint8List salt,
  }) async {
    final secret = await _argon2.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    // extractBytes 返回敏感视图，必须在 destroy 之前完成复制。
    final bytes = Uint8List.fromList(await secret.extractBytes());
    secret.destroy();
    return bytes;
  }
}

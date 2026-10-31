import 'dart:typed_data';

import 'package:cryptography_plus/cryptography_plus.dart';

import 'bytes.dart';

/// HKDF-SHA256 扩展（API.md §4.1）。
///
/// salt 固定为 `cryptoId` UUID 字符串的 UTF-8 字节；info 按用途区分：
/// `eizhu:master:1:authentication` / `key-wrapping` / `device-recovery`。
class HkdfExpand {
  static const String infoAuthentication = 'eizhu:master:1:authentication';
  static const String infoKeyWrapping = 'eizhu:master:1:key-wrapping';
  static const String infoDeviceRecovery = 'eizhu:master:1:device-recovery';

  static final Hkdf _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);

  /// 从 [ikm] 扩展 32 字节。
  static Future<Uint8List> expand({
    required List<int> ikm,
    required String salt,
    required String info,
  }) async {
    final secret = await _hkdf.deriveKey(
      secretKey: SecretKey(ikm),
      nonce: utf8Bytes(salt),
      info: utf8Bytes(info),
    );
    // extractBytes 返回敏感视图，必须在 destroy 之前完成复制。
    final bytes = Uint8List.fromList(await secret.extractBytes());
    secret.destroy();
    return bytes;
  }
}

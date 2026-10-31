import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography_plus/cryptography_plus.dart';

import 'bytes.dart';

/// AES-256-GCM 密封与解封（API.md §4.2/§7.1）。
///
/// 输出布局固定为 `nonce(12) || ciphertext || tag(16)` 的标准 Base64，
/// 与桌面端 `seal()/open()` 逐字节兼容。解封失败抛 [AeadException]。
class Aead {
  static const int nonceLength = 12;
  static const int tagLength = 16;
  static const int minLength = nonceLength + tagLength; // 28

  static final AesGcm _gcm = AesGcm.with256bits();

  static final Random _secure = Random.secure();

  /// 密封任意字节，返回 Base64(nonce || ciphertext || tag)。
  static Future<String> seal({
    required List<int> key,
    required List<int> plain,
    required List<int> aad,
  }) async {
    _checkKey(key);
    final nonce = Uint8List(nonceLength);
    for (var i = 0; i < nonceLength; i++) {
      nonce[i] = _secure.nextInt(256);
    }
    final box = await _gcm.encrypt(
      plain,
      secretKey: SecretKey(key),
      nonce: nonce,
      aad: aad,
    );
    return b64(concat([nonce, box.cipherText, box.mac.bytes]));
  }

  /// 解封 Base64(nonce || ciphertext || tag)，认证失败或格式非法抛 [AeadException]。
  static Future<Uint8List> open({
    required List<int> key,
    required String encoded,
    required List<int> aad,
  }) async {
    _checkKey(key);
    final Uint8List bytes;
    try {
      bytes = b64Strict(encoded);
    } on FormatException {
      throw const AeadException('密文不是有效的标准 Base64');
    }
    if (bytes.length < minLength) {
      throw const AeadException('密文长度不足');
    }
    final nonce = bytes.sublist(0, nonceLength);
    final cipher = bytes.sublist(nonceLength, bytes.length - tagLength);
    final tag = bytes.sublist(bytes.length - tagLength);
    try {
      final plain = await _gcm.decrypt(
        SecretBox(cipher, nonce: nonce, mac: Mac(tag)),
        secretKey: SecretKey(key),
        aad: aad,
      );
      return Uint8List.fromList(plain);
    } on SecretBoxAuthenticationError {
      throw const AeadException('认证失败：密钥错误或数据已损坏');
    }
  }

  static void _checkKey(List<int> key) {
    if (key.length != 32) throw const AeadException('密钥必须为 32 字节');
  }
}

class AeadException implements Exception {
  final String message;

  const AeadException(this.message);

  @override
  String toString() => 'AeadException: $message';
}

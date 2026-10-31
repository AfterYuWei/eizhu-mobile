import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:uuid/uuid.dart';

import 'aead.dart';
import 'bytes.dart';
import 'hkdf.dart';
import 'kdf.dart';

/// 登录/注册响应中的密钥包（Master Key Envelope，API.md §4.2）。
class MasterKeyEnvelope {
  final String cryptoId;
  final String salt;
  final String wrappedKey;
  final int version;
  final int revision;

  const MasterKeyEnvelope({
    required this.cryptoId,
    required this.salt,
    required this.wrappedKey,
    required this.version,
    required this.revision,
  });

  factory MasterKeyEnvelope.fromJson(Map<String, dynamic> json) {
    final cryptoId = json['cryptoId'];
    final salt = json['salt'];
    final wrappedKey = json['wrappedKey'];
    final version = json['version'];
    final revision = json['revision'];
    if (cryptoId is! String || cryptoId.isEmpty) {
      throw const MasterKeyFormatException('cryptoId 无效');
    }
    if (salt is! String || salt.length != 24) {
      throw const MasterKeyFormatException('salt 必须是 16 字节标准 Base64');
    }
    // 12 + 32 + 16 = 60 字节 → 80 个 Base64 字符。
    if (wrappedKey is! String || wrappedKey.length != 80) {
      throw const MasterKeyFormatException('wrappedKey 必须是 60 字节标准 Base64');
    }
    if (version is! int || version != 2) {
      throw const MasterKeyFormatException('不支持的密钥包版本');
    }
    if (revision is! int || revision < 0) {
      throw const MasterKeyFormatException('revision 无效');
    }
    return MasterKeyEnvelope(
      cryptoId: cryptoId,
      salt: salt,
      wrappedKey: wrappedKey,
      version: version,
      revision: revision,
    );
  }

  Map<String, dynamic> toJson() => {
        'cryptoId': cryptoId,
        'salt': salt,
        'wrappedKey': wrappedKey,
        'version': version,
        'revision': revision,
      };

  /// AAD：`eizhu:master:1:{cryptoId}:dek`。
  Uint8List aad() => utf8Bytes('eizhu:master:1:$cryptoId:dek');
}

class MasterKeyFormatException implements Exception {
  final String message;

  const MasterKeyFormatException(this.message);

  @override
  String toString() => 'MasterKeyFormatException: $message';
}

/// 主密码派生材料与 DEK 包装（对应桌面 `account/crypto.ts`）。
///
/// 明文主密码与 DEK 只出现在客户端内存中，绝不发送服务端。
class MasterKeys {
  static final Random _secure = Random.secure();
  static const Uuid _uuid = Uuid();

  /// 生成注册用随机参数：新 cryptoId 与 16 字节盐。
  static ({String cryptoId, String salt}) newParameters() {
    return (
      cryptoId: _uuid.v4(),
      salt: b64(_randomBytes(16)),
    );
  }

  /// 生成随机 32 字节 DEK。
  static Uint8List newDek() => _randomBytes(32);

  /// 由主密码与参数派生 32 字节认证凭据的标准 Base64（`credential`）。
  static Future<String> deriveCredential({
    required String password,
    required String cryptoId,
    required String salt,
  }) async {
    final root = await MasterKdf.deriveRoot(password: password, salt: b64Strict(salt));
    try {
      final credential = await HkdfExpand.expand(
        ikm: root,
        salt: cryptoId,
        info: HkdfExpand.infoAuthentication,
      );
      return b64(credential);
    } finally {
      wipe(root);
    }
  }

  /// 派生包装密钥（key-wrapping）。
  static Future<Uint8List> deriveWrappingKey({
    required String password,
    required String cryptoId,
    required String salt,
  }) async {
    final root = await MasterKdf.deriveRoot(password: password, salt: b64Strict(salt));
    try {
      return await HkdfExpand.expand(
        ikm: root,
        salt: cryptoId,
        info: HkdfExpand.infoKeyWrapping,
      );
    } finally {
      wipe(root);
    }
  }

  /// 用包装密钥解出 32 字节 DEK（登录 `master.open`）。
  static Future<Uint8List> unwrapDek({
    required Uint8List wrappingKey,
    required MasterKeyEnvelope keys,
  }) async {
    final dek = await Aead.open(
      key: wrappingKey,
      encoded: keys.wrappedKey,
      aad: keys.aad(),
    );
    if (dek.length != 32) {
      wipe(dek);
      throw const MasterKeyFormatException('加密密钥包无效');
    }
    return dek;
  }

  /// 用包装密钥密封 DEK（注册/改密 `master.create`）。
  static Future<String> wrapDek({
    required Uint8List wrappingKey,
    required Uint8List dek,
    required String cryptoId,
  }) async {
    if (dek.length != 32) throw const MasterKeyFormatException('数据密钥无效');
    final aad = utf8Bytes('eizhu:master:1:$cryptoId:dek');
    return Aead.seal(key: wrappingKey, plain: dek, aad: aad);
  }

  /// 设备恢复凭据：HKDF(DEK, salt=cryptoId, info=device-recovery) 的标准 Base64。
  static Future<String> recoveryCredential({
    required Uint8List dek,
    required String cryptoId,
  }) async {
    final recovery = await HkdfExpand.expand(
      ikm: dek,
      salt: cryptoId,
      info: HkdfExpand.infoDeviceRecovery,
    );
    try {
      return b64(recovery);
    } finally {
      wipe(recovery);
    }
  }

  /// recoveryCredential 的 SHA-256 小写十六进制摘要（注册上送字段）。
  static Future<String> recoveryHash({
    required Uint8List dek,
    required String cryptoId,
  }) async {
    final credential = await recoveryCredential(dek: dek, cryptoId: cryptoId);
    final hash = crypto.sha256.convert(utf8Bytes(credential));
    return hash.toString();
  }

  static Uint8List _randomBytes(int length) {
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = _secure.nextInt(256);
    }
    return bytes;
  }
}

import 'dart:convert';
import 'dart:typed_data';

import '../models/entities.dart';
import 'aead.dart';
import 'bytes.dart';

/// 条目密文 seal/open（对应桌面 `sync/crypto.ts` 的 itemAad + seal/open）。
///
/// AAD 为紧凑 JSON 数组（字段顺序固定，JSON.stringify 等价构造）：
/// `["eizhu:item",2,userId,itemType,itemId,revision,epoch,1,deleted]`
class ItemCipher {
  static const int keyVersion = 1;
  static const int protocolVersion = 2;
  static const int maxPayloadChars = 2 * 1024 * 1024;

  /// 构造条目 AAD 的 UTF-8 字节。所有整数必须是安全整数。
  static Uint8List aad({
    required int userId,
    required ItemType itemType,
    required String itemId,
    required int revision,
    required int epoch,
    required bool deleted,
  }) {
    _checkSafeInt(userId, 'userId');
    _checkSafeInt(revision, 'revision');
    _checkSafeInt(epoch, 'epoch');
    if (userId <= 0) throw const ItemCipherException('userId 无效');
    // Dart jsonEncode 对数组的紧凑输出与 Node JSON.stringify 一致（无空格）。
    final array = [
      'eizhu:item',
      ItemCipher.protocolVersion,
      userId,
      itemType.wire,
      itemId,
      revision,
      epoch,
      ItemCipher.keyVersion,
      deleted,
    ];
    return utf8Bytes(jsonEncode(array));
  }

  /// 加密条目明文（portable JSON 字节），返回 Base64 密文。
  static Future<String> seal({
    required List<int> dek,
    required int userId,
    required ItemType itemType,
    required String itemId,
    required int revision,
    required int epoch,
    required bool deleted,
    required List<int> plain,
  }) {
    return Aead.seal(
      key: dek,
      plain: plain,
      aad: aad(
        userId: userId,
        itemType: itemType,
        itemId: itemId,
        revision: revision,
        epoch: epoch,
        deleted: deleted,
      ),
    );
  }

  /// 解密条目密文，返回 portable JSON 明文字节。
  static Future<Uint8List> open({
    required List<int> dek,
    required int userId,
    required ItemType itemType,
    required String itemId,
    required int revision,
    required int epoch,
    required bool deleted,
    required String payload,
  }) {
    return Aead.open(
      key: dek,
      encoded: payload,
      aad: aad(
        userId: userId,
        itemType: itemType,
        itemId: itemId,
        revision: revision,
        epoch: epoch,
        deleted: deleted,
      ),
    );
  }

  static void _checkSafeInt(int value, String name) {
    if (value.abs() > 9007199254740991) {
      throw ItemCipherException('$name 超出安全整数范围');
    }
  }
}

class ItemCipherException implements Exception {
  final String message;

  const ItemCipherException(this.message);

  @override
  String toString() => 'ItemCipherException: $message';
}

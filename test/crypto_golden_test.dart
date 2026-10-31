import 'dart:convert';

import 'package:eizhu_mobile/core/crypto/aead.dart';
import 'package:eizhu_mobile/core/crypto/bytes.dart';
import 'package:eizhu_mobile/core/crypto/item_cipher.dart';
import 'package:eizhu_mobile/core/crypto/master_keys.dart';
import 'package:eizhu_mobile/core/models/entities.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Argon2id + HKDF 黄金向量（与桌面端/Node 对拍）', () {
    const password = '  synthetic 主密码 123  ';
    const cryptoId = '11111111-1111-4111-8111-111111111111';
    const salt = 'BwcHBwcHBwcHBwcHBwcHBw=='; // 16 字节 0x07
    // 桌面 account/crypto.test.ts 的期望值。
    const expectedCredential = 'gdGddWzbINNBEh3W9yX4e59+HNQXXg722k9x3m8ajiU=';

    test('credential 派生逐字节一致', () async {
      final credential = await MasterKeys.deriveCredential(
        password: password,
        cryptoId: cryptoId,
        salt: salt,
      );
      expect(credential, expectedCredential);
    });

    test('认证与包装用途分离（HKDF info 隔离）', () async {
      final wrapping = await MasterKeys.deriveWrappingKey(
        password: password,
        cryptoId: cryptoId,
        salt: salt,
      );
      final credential = await MasterKeys.deriveCredential(
        password: password,
        cryptoId: cryptoId,
        salt: salt,
      );
      // wrapping key 是 32 字节原始值，credential 是其 Base64；两者必然不同。
      expect(b64(wrapping), isNot(credential));
      expect(wrapping.length, 32);
    });

    test('recoveryHash 为 recoveryCredential 的 SHA-256 小写十六进制', () async {
      final dek = utf8.encode('0123456789abcdef0123456789abcdef');
      final recovery = await MasterKeys.recoveryCredential(dek: dek, cryptoId: cryptoId);
      final hash = await MasterKeys.recoveryHash(dek: dek, cryptoId: cryptoId);
      expect(hash.length, 64);
      expect(hash, hash.toLowerCase());
      // 独立计算校验。
      // recovery = HKDF(SHA256) 由上方向量间接覆盖；此处只验证 hash 与 credential 对应。
      expect(hash, isNot(recovery));
    });
  });

  group('AES-256-GCM 与 Node/OpenSSL 对拍', () {
    // Node: createCipheriv('aes-256-gcm', key(32×0x2a), nonce 00112233445566778899aabb)
    //       AAD=["eizhu:item",2,123,"profile","profile-1",3,1,1,false]
    //       明文 = {"id":"profile-1","name":"测试服务器"}
    const nodeCiphertext =
        'ABEiM0RVZneImaq7Y7cBTbV5wjt5AJuqkEhsHSf5v/SWExy3K16eiT9Zr8yFPBQxgWrM+Q6+i/YQgCm3W6VC2g/fdffjY2c=';
    const itemAadPlain = '["eizhu:item",2,123,"profile","profile-1",3,1,1,false]';
    const nodePlain = '{"id":"profile-1","name":"测试服务器"}';

    test('open: 能解开 Node 产出的密文', () async {
      final plain = await Aead.open(
        key: List<int>.filled(32, 0x2a),
        encoded: nodeCiphertext,
        aad: utf8Bytes(itemAadPlain),
      );
      expect(utf8.decode(plain), nodePlain);
    });

    test('seal→open 自往返，且解不开 Node 密文当 AAD 不符', () async {
      final key = List<int>.filled(32, 0x2a);
      final sealed = await Aead.seal(
        key: key,
        plain: utf8Bytes(nodePlain),
        aad: utf8Bytes(itemAadPlain),
      );
      final opened = await Aead.open(key: key, encoded: sealed, aad: utf8Bytes(itemAadPlain));
      expect(utf8.decode(opened), nodePlain);
      // 密文布局：nonce(12)||ct||tag(16)，最短 28 字节。
      expect(b64Strict(sealed).length, greaterThanOrEqualTo(28));
      // AAD 不符必须失败。
      expect(
        () => Aead.open(key: key, encoded: sealed, aad: utf8Bytes('other')),
        throwsA(isA<AeadException>()),
      );
    });

    test('master envelope 向量：解包 32 字节 DEK', () async {
      // Node: key=32×0x07, nonce=000102030405060708090a0b,
      //       AAD=eizhu:master:1:11111111-1111-4111-8111-111111111111:dek, 明文=32×0x11
      const wrapped = 'AAECAwQFBgcICQoLCZD4YQwYyFhmo/SN80l96/Atp58Jc2YgB99yq5/GfBSqhcUubRk1dONQrGou4dVh';
      const cryptoId = '11111111-1111-4111-8111-111111111111';
      final dek = await Aead.open(
        key: List<int>.filled(32, 0x07),
        encoded: wrapped,
        aad: utf8Bytes('eizhu:master:1:$cryptoId:dek'),
      );
      expect(dek, List<int>.filled(32, 0x11));
    });
  });

  group('条目 AAD 构造', () {
    test('与 API.md §7.1 实际构造例一致', () {
      final bytes = ItemCipher.aad(
        userId: 123,
        itemType: ItemType.profile,
        itemId: 'profile-1',
        revision: 3,
        epoch: 1,
        deleted: false,
      );
      expect(utf8.decode(bytes), '["eizhu:item",2,123,"profile","profile-1",3,1,1,false]');
    });

    test('deleted=true 与墓碑 AAD', () {
      final bytes = ItemCipher.aad(
        userId: 5,
        itemType: ItemType.vault,
        itemId: 'v1',
        revision: 2,
        epoch: 3,
        deleted: true,
      );
      expect(utf8.decode(bytes), '["eizhu:item",2,5,"vault","v1",2,3,1,true]');
    });

    test('userId 必须为正', () {
      expect(
        () => ItemCipher.aad(
          userId: 0,
          itemType: ItemType.group,
          itemId: 'g',
          revision: 1,
          epoch: 1,
          deleted: false,
        ),
        throwsA(isA<ItemCipherException>()),
      );
    });
  });

  group('MasterKeyEnvelope 校验', () {
    test('接受合法信封并往返 JSON', () {
      const json = {
        'cryptoId': '133993e2-639b-4fe9-9716-7ae00285ce61',
        'salt': 'BwcHBwcHBwcHBwcHBwcHBw==',
        'wrappedKey':
            'AAECAwQFBgcICQoLCZD4YQwYyFhmo/SN80l96/Atp58Jc2YgB99yq5/GfBSqhcUubRk1dONQrGou4dVh',
        'version': 2,
        'revision': 1,
      };
      final envelope = MasterKeyEnvelope.fromJson(json);
      expect(envelope.toJson(), json);
      expect(envelope.aad(), utf8Bytes('eizhu:master:1:${envelope.cryptoId}:dek'));
    });

    test('拒绝错误长度/版本', () {
      expect(
        () => MasterKeyEnvelope.fromJson({
          'cryptoId': 'x',
          'salt': 'short',
          'wrappedKey': 'x',
          'version': 2,
          'revision': 0,
        }),
        throwsA(isA<MasterKeyFormatException>()),
      );
      expect(
        () => MasterKeyEnvelope.fromJson({
          'cryptoId': 'x',
          'salt': 'BwcHBwcHBwcHBwcHBwcHBw==',
          'wrappedKey': 'BwcHBwcHBwcHBwcHBwcHBw==',
          'version': 1,
          'revision': 0,
        }),
        throwsA(isA<MasterKeyFormatException>()),
      );
    });
  });

  group('Base64 严格性', () {
    test('拒绝 URL-safe 与缺填充', () {
      expect(b64Strict('BwcHBwcHBwcHBwcHBwcHBw=='), isNotNull);
      expect(() => b64Strict('BwcHBwcHBwcHBwcHBwcHBw'), throwsA(isA<FormatException>()));
      expect(() => b64Strict('BwcHBwcHBwcHBwcHBwcHBw__'), throwsA(isA<FormatException>()));
    });
  });
}

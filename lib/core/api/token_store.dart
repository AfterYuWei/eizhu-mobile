import 'dart:typed_data';

import '../crypto/bytes.dart' as bytes_util;
import '../storage/secure_store.dart' show SecureKeys, SecureStore;

/// 登录会话（TokenResponse，API.md §3.1）。
class TokenResponse {
  final String accessToken;
  final String refreshToken;
  final int expiresIn;
  final SessionUser user;

  const TokenResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
    required this.user,
  });

  factory TokenResponse.fromJson(Map<String, dynamic> json) {
    final access = json['accessToken'];
    final refresh = json['refreshToken'];
    final expiresIn = json['expiresIn'];
    final user = json['user'];
    if (access is! String || access.isEmpty) throw const SessionFormatException('accessToken 无效');
    if (refresh is! String || refresh.isEmpty) throw const SessionFormatException('refreshToken 无效');
    if (expiresIn is! int || expiresIn <= 0) throw const SessionFormatException('expiresIn 无效');
    if (user is! Map<String, dynamic>) throw const SessionFormatException('user 无效');
    return TokenResponse(
      accessToken: access,
      refreshToken: refresh,
      expiresIn: expiresIn,
      user: SessionUser.fromJson(user),
    );
  }

  Map<String, dynamic> toJson() => {
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'expiresIn': expiresIn,
        'user': user.toJson(),
      };
}

class SessionUser {
  final int id;
  final String email;
  final int storageUsed;
  final int storageQuota;
  final bool emailVerified;
  final bool verificationRequired;

  const SessionUser({
    required this.id,
    required this.email,
    required this.storageUsed,
    required this.storageQuota,
    required this.emailVerified,
    required this.verificationRequired,
  });

  factory SessionUser.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final email = json['email'];
    if (id is! int || id <= 0) throw const SessionFormatException('用户 id 无效');
    if (email is! String || email.isEmpty) throw const SessionFormatException('邮箱无效');
    return SessionUser(
      id: id,
      email: email,
      storageUsed: (json['storageUsed'] as num?)?.toInt() ?? 0,
      storageQuota: (json['storageQuota'] as num?)?.toInt() ?? 0,
      emailVerified: json['emailVerified'] == true,
      verificationRequired: json['verificationRequired'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'storageUsed': storageUsed,
        'storageQuota': storageQuota,
        'emailVerified': emailVerified,
        'verificationRequired': verificationRequired,
      };
}

class SessionFormatException implements Exception {
  final String message;

  const SessionFormatException(this.message);

  @override
  String toString() => 'SessionFormatException: $message';
}

/// 会话持久化：Token 与 DEK 保存于系统安全存储（Keychain/Keystore）。
class SessionStore {
  final SecureStore store;

  SessionStore(this.store);

  Future<void> saveTokens(TokenResponse tokens, {required int receivedAtEpoch}) async {
    await store.write(SecureKeys.accessToken, tokens.accessToken);
    await store.write(SecureKeys.refreshToken, tokens.refreshToken);
    await store.write(SecureKeys.expiresAt, '${receivedAtEpoch + tokens.expiresIn}');
    await store.write(SecureKeys.userId, '${tokens.user.id}');
    await store.write(SecureKeys.userEmail, tokens.user.email);
  }

  Future<String?> accessToken() => store.read(SecureKeys.accessToken);

  Future<String?> refreshToken() => store.read(SecureKeys.refreshToken);

  /// access token 预期过期时间（epoch 秒）。
  Future<int?> expiresAtEpoch() async {
    final raw = await store.read(SecureKeys.expiresAt);
    if (raw == null) return null;
    return int.tryParse(raw);
  }

  Future<int?> userId() async {
    final raw = await store.read(SecureKeys.userId);
    return raw == null ? null : int.tryParse(raw);
  }

  Future<String?> userEmail() => store.read(SecureKeys.userEmail);

  Future<void> saveDek(Uint8List dek, String cryptoId) async {
    await store.write(SecureKeys.dek, bytes_util.b64(dek));
    await store.write(SecureKeys.cryptoId, cryptoId);
  }

  Future<Uint8List?> dek() async {
    final raw = await store.read(SecureKeys.dek);
    if (raw == null) return null;
    try {
      return bytes_util.b64Strict(raw);
    } on FormatException {
      return null;
    }
  }

  Future<String?> cryptoId() => store.read(SecureKeys.cryptoId);

  /// 注销：清空账号令牌和解锁材料。
  Future<void> clear() async {
    for (final key in [
      SecureKeys.accessToken,
      SecureKeys.refreshToken,
      SecureKeys.expiresAt,
      SecureKeys.userId,
      SecureKeys.userEmail,
      SecureKeys.dek,
      SecureKeys.cryptoId,
    ]) {
      await store.delete(key);
    }
  }
}

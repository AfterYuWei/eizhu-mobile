import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 敏感数据存储抽象（iOS Keychain / Android Keystore）。
abstract class SecureStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);

  Future<void> deleteAll();
}

/// 会话存储键。Token 与 DEK 只保存在系统安全存储中，绝不进普通偏好或日志。
class SecureKeys {
  static const accessToken = 'auth.access_token';
  static const refreshToken = 'auth.refresh_token';
  static const expiresAt = 'auth.expires_at'; // epoch seconds
  static const userId = 'auth.user_id';
  static const userEmail = 'auth.user_email';
  static const dek = 'keys.dek'; // base64，32 字节
  static const cryptoId = 'keys.crypto_id';
  static const legacyWorkspaceOwner = 'workspace.legacy_owner';
}

class FlutterSecureStore implements SecureStore {
  final FlutterSecureStorage _storage;

  FlutterSecureStore()
      : _storage = const FlutterSecureStorage(
          iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
        );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<void> deleteAll() => _storage.deleteAll();
}

/// 测试用内存实现。
class InMemorySecureStore implements SecureStore {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<void> deleteAll() async => _values.clear();
}

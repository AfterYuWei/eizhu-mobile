import 'dart:typed_data';

import 'package:dio/dio.dart' show DioException;

import '../crypto/aead.dart';
import '../crypto/bytes.dart';
import '../crypto/master_keys.dart';
import 'account_api.dart';
import 'errors.dart';
import 'token_store.dart';

/// 认证编排：注册、登录、Token 轮换、会话恢复与注销。
///
/// 主密码只在内存参与派生，从不落盘、从不上送；DEK 解出后进安全存储。
class AuthService {
  final AccountApi api;
  final SessionStore sessionStore;
  Future<TokenResponse?>? _refreshInFlight;
  bool _loggingOut = false;

  AuthService({required this.api, required this.sessionStore});

  /// 已有账号主密码登录（API.md §10 新设备流程 1–2 步）。
  Future<SessionUser> login({
    required String email,
    required String masterPassword,
  }) async {
    final parameters = await api.masterParameters(email);
    final credential = await MasterKeys.deriveCredential(
      password: masterPassword,
      cryptoId: parameters.cryptoId,
      salt: parameters.salt,
    );
    final session = await api.masterLogin(email: email, credential: credential);
    final envelope = MasterKeyEnvelope.fromJson(session.keys);
    // 服务端密钥包参数必须与 parameters 一致（协议要求核对身份）。
    if (envelope.cryptoId != parameters.cryptoId || envelope.salt != parameters.salt) {
      throw const ApiError(0, 'SYNC_CRYPTO', '密钥包参数与登录参数不一致');
    }
    final wrapping = await MasterKeys.deriveWrappingKey(
      password: masterPassword,
      cryptoId: parameters.cryptoId,
      salt: parameters.salt,
    );
    Uint8List dek;
    try {
      dek = await MasterKeys.unwrapDek(wrappingKey: wrapping, keys: envelope);
    } on AeadException {
      // 与桌面端一致：包装密钥与密文不符按主密码错误/数据损坏处理。
      throw const ApiError(401, 'SYNC_CRYPTO', '主密码错误或加密数据已损坏');
    } finally {
      wipe(wrapping);
    }
    await _persist(session, dek: dek, cryptoId: envelope.cryptoId);
    return session.tokens.user;
  }

  /// 创建账号（注册流程步骤 C/D：本地生成参数与 DEK 并包装）。
  Future<SessionUser> createAccount({
    required String email,
    required String ticket,
    required String masterPassword,
  }) async {
    final parameters = MasterKeys.newParameters();
    final credential = await MasterKeys.deriveCredential(
      password: masterPassword,
      cryptoId: parameters.cryptoId,
      salt: parameters.salt,
    );
    final wrapping = await MasterKeys.deriveWrappingKey(
      password: masterPassword,
      cryptoId: parameters.cryptoId,
      salt: parameters.salt,
    );
    final dek = MasterKeys.newDek();
    final wrappedKey = await MasterKeys.wrapDek(
      wrappingKey: wrapping,
      dek: dek,
      cryptoId: parameters.cryptoId,
    );
    wipe(wrapping);
    final envelope = MasterKeyEnvelope(
      cryptoId: parameters.cryptoId,
      salt: parameters.salt,
      wrappedKey: wrappedKey,
      version: 2,
      revision: 0,
    );
    final recoveryHash = await MasterKeys.recoveryHash(dek: dek, cryptoId: parameters.cryptoId);
    final session = await api.register(
      email: email,
      ticket: ticket,
      credential: credential,
      keys: envelope.toJson(),
      recoveryHash: recoveryHash,
    );
    await _persist(session, dek: dek, cryptoId: parameters.cryptoId);
    return session.tokens.user;
  }

  /// Token 轮换：一次性刷新并原子保存（旧 refresh token 立即失效）。
  Future<TokenResponse?> refreshTokens({int safetyWindowSeconds = 30}) async {
    if (_loggingOut) return null;
    return _refreshInFlight ??= _rotateTokens().whenComplete(
      () => _refreshInFlight = null,
    );
  }

  Future<TokenResponse?> _rotateTokens() async {
    final refresh = await sessionStore.refreshToken();
    if (refresh == null || refresh.isEmpty) return null;
    final tokens = await api.refresh(refresh);
    await sessionStore.saveTokens(tokens, receivedAtEpoch: DateTime.now().epochSeconds);
    return tokens;
  }

  /// access token 是否临近过期（提前 [safetyWindowSeconds] 秒）。
  Future<bool> needsProactiveRefresh({int safetyWindowSeconds = 30}) async {
    final expiresAt = await sessionStore.expiresAtEpoch();
    if (expiresAt == null) return true;
    final now = DateTime.now().epochSeconds;
    return now >= expiresAt - safetyWindowSeconds;
  }

  /// 会话恢复：有 Token 且有 DEK 才视为完整会话。
  Future<SessionUser?> restoreSession() async {
    final access = await sessionStore.accessToken();
    final dek = await sessionStore.dek();
    final userId = await sessionStore.userId();
    final email = await sessionStore.userEmail();
    if (access == null || dek == null || userId == null || email == null) return null;
    return SessionUser(
      id: userId,
      email: email,
      storageUsed: 0,
      storageQuota: 0,
      emailVerified: true,
      verificationRequired: false,
    );
  }

  /// 注销：撤销 refresh token（尽力而为）并清空本地敏感材料。
  Future<void> logout() async {
    _loggingOut = true;
    try {
      try {
        await _refreshInFlight;
      } on ApiError {
        // 刷新失败时仍撤销已保存的令牌。
      } on DioException {
        // 网络故障时仍清除本地会话。
      }
      final access = await sessionStore.accessToken();
      final refresh = await sessionStore.refreshToken();
      if (refresh != null) {
        try {
          await api.logout(refreshToken: refresh, accessToken: access);
        } on ApiError {
          // 注销失败不阻断本地清理。
        } on DioException {
          // 服务器不可达时仍退出本地账号空间。
        }
      }
      await sessionStore.clear();
    } finally {
      _loggingOut = false;
    }
  }

  Future<void> _persist(MasterSession session, {required Uint8List dek, required String cryptoId}) async {
    await sessionStore.saveTokens(session.tokens, receivedAtEpoch: DateTime.now().epochSeconds);
    await sessionStore.saveDek(dek, cryptoId);
  }
}

extension EpochSeconds on DateTime {
  int get epochSeconds => millisecondsSinceEpoch ~/ 1000;
}

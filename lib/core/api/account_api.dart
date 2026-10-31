import 'package:dio/dio.dart';

import 'errors.dart';
import 'token_store.dart';

/// 邮箱验证码挑战（POST /api/auth/master/registration/send 响应）。
class RegistrationChallenge {
  final String challengeId;
  final String expiresAt;
  final int retryAfterSeconds;

  const RegistrationChallenge({
    required this.challengeId,
    required this.expiresAt,
    required this.retryAfterSeconds,
  });

  factory RegistrationChallenge.fromJson(Map<String, dynamic> json) {
    final challengeId = json['challengeId'];
    if (challengeId is! String || challengeId.isEmpty) {
      throw const SessionFormatException('challengeId 无效');
    }
    return RegistrationChallenge(
      challengeId: challengeId,
      expiresAt: json['expiresAt'] is String ? json['expiresAt'] as String : '',
      retryAfterSeconds: (json['retryAfterSeconds'] as num?)?.toInt() ?? 60,
    );
  }
}

/// 主密码派生参数（POST /api/auth/master/parameters 响应）。
class MasterParameters {
  final String cryptoId;
  final String salt;
  final int revision;

  const MasterParameters({required this.cryptoId, required this.salt, required this.revision});

  factory MasterParameters.fromJson(Map<String, dynamic> json) {
    final cryptoId = json['cryptoId'];
    final salt = json['salt'];
    final revision = json['revision'];
    if (cryptoId is! String || cryptoId.isEmpty) throw const SessionFormatException('cryptoId 无效');
    if (salt is! String || salt.isEmpty) throw const SessionFormatException('salt 无效');
    if (revision is! int) throw const SessionFormatException('revision 无效');
    return MasterParameters(cryptoId: cryptoId, salt: salt, revision: revision);
  }
}

/// 登录/注册成功响应：会话 + 密钥包。
class MasterSession {
  final TokenResponse tokens;
  final Map<String, dynamic> keys;

  const MasterSession({required this.tokens, required this.keys});

  factory MasterSession.fromJson(Map<String, dynamic> json) {
    final tokens = json['tokens'];
    final keys = json['keys'];
    if (tokens is! Map<String, dynamic>) throw const SessionFormatException('tokens 缺失');
    if (keys is! Map<String, dynamic>) throw const SessionFormatException('keys 缺失');
    return MasterSession(tokens: TokenResponse.fromJson(tokens), keys: keys);
  }
}

/// 账号 API（API.md §3）：master-v1 注册/登录、Token 轮换、邮箱验证。
class AccountApi {
  final Dio dio;

  AccountApi(this.dio);

  Future<Map<String, dynamic>> _json(Response<Map<String, dynamic>?> response) async {
    final status = response.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      throw ApiError.fromStatus(status, response.data);
    }
    final data = response.data;
    if (data == null) throw ApiError(status, 'EMPTY_RESPONSE', '响应缺少内容');
    return data;
  }

  Future<void> _ok(Response<dynamic> response) async {
    final status = response.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      throw ApiError.fromStatus(status, response.data);
    }
    return;
  }

  // ----------------------------------------------------------- 注册流

  Future<RegistrationChallenge> registrationSend(String email) async {
    final res = await dio.post<Map<String, dynamic>>(
      '/api/auth/master/registration/send',
      data: {'email': email},
    );
    return RegistrationChallenge.fromJson(await _json(res));
  }

  Future<String> registrationVerify({
    required String email,
    required String challengeId,
    required String code,
  }) async {
    final res = await dio.post<Map<String, dynamic>>(
      '/api/auth/master/registration/verify',
      data: {'email': email, 'challengeId': challengeId, 'code': code},
    );
    final body = await _json(res);
    final ticket = body['ticket'];
    if (ticket is! String || ticket.isEmpty) {
      throw const SessionFormatException('ticket 无效');
    }
    return ticket;
  }

  Future<MasterSession> register({
    required String email,
    required String ticket,
    required String credential,
    required Map<String, dynamic> keys,
    required String recoveryHash,
  }) async {
    final res = await dio.post<Map<String, dynamic>>(
      '/api/auth/master/register',
      data: {
        'email': email,
        'ticket': ticket,
        'credential': credential,
        'keys': keys,
        'recoveryHash': recoveryHash,
      },
    );
    return MasterSession.fromJson(await _json(res));
  }

  // ----------------------------------------------------------- 登录流

  Future<MasterParameters> masterParameters(String email) async {
    final res = await dio.post<Map<String, dynamic>>(
      '/api/auth/master/parameters',
      data: {'email': email},
    );
    return MasterParameters.fromJson(await _json(res));
  }

  Future<MasterSession> masterLogin({
    required String email,
    required String credential,
  }) async {
    final res = await dio.post<Map<String, dynamic>>(
      '/api/auth/master/login',
      data: {'email': email, 'credential': credential},
    );
    return MasterSession.fromJson(await _json(res));
  }

  // ------------------------------------------------- Token 与当前用户

  Future<TokenResponse> refresh(String refreshToken) async {
    final res = await dio.post<Map<String, dynamic>>(
      '/api/auth/refresh',
      data: {'refreshToken': refreshToken},
    );
    return TokenResponse.fromJson(await _json(res));
  }

  Future<Map<String, dynamic>> me() async {
    final res = await dio.get<Map<String, dynamic>>('/api/auth/me');
    return _json(res);
  }

  Future<void> logout({required String refreshToken, String? accessToken}) async {
    final res = await dio.post(
      '/api/auth/logout',
      data: {'refreshToken': refreshToken},
      options: accessToken == null ? null : Options(headers: {'Authorization': 'Bearer $accessToken'}),
    );
    await _ok(res);
  }

  // --------------------------------------------------------- 邮箱验证

  Future<void> emailSend() async {
    final res = await dio.post('/api/auth/email/send');
    await _ok(res);
  }

  Future<void> emailVerify(String code) async {
    final res = await dio.post('/api/auth/email/verify', data: {'code': code});
    await _ok(res);
  }

  // ----------------------------------------------------- 主密码管理

  Future<void> masterChange({
    required String credential,
    required String newCredential,
    required Map<String, dynamic> keys,
  }) async {
    final res = await dio.post<Map<String, dynamic>>(
      '/api/auth/master/change',
      data: {'credential': credential, 'newCredential': newCredential, 'keys': keys},
    );
    await _ok(res);
  }
}

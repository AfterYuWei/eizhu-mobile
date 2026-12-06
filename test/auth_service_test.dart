import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eizhu_mobile/core/api/account_api.dart';
import 'package:eizhu_mobile/core/api/api_client.dart';
import 'package:eizhu_mobile/core/api/auth_service.dart';
import 'package:eizhu_mobile/core/api/errors.dart';
import 'package:eizhu_mobile/core/api/token_store.dart';
import 'package:eizhu_mobile/core/crypto/bytes.dart';
import 'package:eizhu_mobile/core/crypto/master_keys.dart';
import 'package:eizhu_mobile/core/storage/secure_store.dart';
import 'package:flutter_test/flutter_test.dart';

/// 本地假 Admin：实现 master-v1 认证闭环的最小协议，验证编排与拦截器逻辑。
/// 密码学正确性已由黄金向量测试覆盖，这里复用同一实现预置服务端状态。
void main() {
  late HttpServer server;
  late FakeAdmin fake;

  setUpAll(() async {
    fake = FakeAdmin();
    await fake.prepare();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(fake.handle);
  });

  tearDownAll(() async {
    await server.close(force: true);
  });

  late SessionStore sessionStore;
  late AuthService auth;
  late AccountApi accountApi;

  setUp(() {
    sessionStore = SessionStore(InMemorySecureStore());
    final dio = buildDio(
      session: sessionStore,
      refresh: () => auth.refreshTokens(),
      baseUrl: 'http://127.0.0.1:${server.port}',
    );
    accountApi = AccountApi(dio);
    auth = AuthService(api: accountApi, sessionStore: sessionStore);
  });

  group('主密码登录', () {
    test('正确密码：解出 DEK 并持久化会话', () async {
      final user = await auth.login(email: fake.email, masterPassword: fake.password);
      expect(user.id, fake.userId);
      expect(user.email, fake.email);
      expect(await sessionStore.accessToken(), isNotNull);
      final dek = await sessionStore.dek();
      expect(dek, fake.dek);
      expect(await sessionStore.cryptoId(), fake.cryptoId);
    });

    test('错误密码：401 INVALID_CREDENTIALS', () async {
      await expectLater(
        auth.login(email: fake.email, masterPassword: 'WrongPassword1!'),
        throwsA(isA<ApiError>().having((e) => e.code, 'code', 'INVALID_CREDENTIALS')),
      );
    });

    test('密钥包损坏：SYNC_CRYPTO', () async {
      fake.tamperEnvelope = true;
      await expectLater(
        auth.login(email: fake.email, masterPassword: fake.password),
        throwsA(isA<ApiError>().having((e) => e.code, 'code', 'SYNC_CRYPTO')),
      );
      fake.tamperEnvelope = false;
    });
  });

  group('Token 轮换', () {
    test('刷新成功并原子替换', () async {
      await auth.login(email: fake.email, masterPassword: fake.password);
      final oldAccess = await sessionStore.accessToken();
      final tokens = await auth.refreshTokens();
      expect(tokens, isNotNull);
      expect(tokens!.accessToken, isNot(oldAccess));
      expect(await sessionStore.accessToken(), tokens.accessToken);
      // 旧 refresh token 已轮换失效。
      await expectLater(
        accountApi.refresh(fake.firstRefreshToken!),
        throwsA(isA<ApiError>().having((e) => e.code, 'code', 'INVALID_REFRESH_TOKEN')),
      );
    });

    test('拦截器：401 后刷新并重试原请求', () async {
      await auth.login(email: fake.email, masterPassword: fake.password);
      fake.invalidateAccess();
      final me = await accountApi.me();
      expect(me['id'], fake.userId);
      expect(await sessionStore.accessToken(), fake.validAccess);
    });

    test('拦截器：空 body 401（服务器对过期 token 的实际行为）也刷新重试', () async {
      await auth.login(email: fake.email, masterPassword: fake.password);
      fake.invalidateAccess();
      fake.emptyBody401 = true;
      final me = await accountApi.me();
      expect(me['id'], fake.userId);
      expect(await sessionStore.accessToken(), fake.validAccess);
    });

    test('刷新失败：不重试，向上抛 401', () async {
      await auth.login(email: fake.email, masterPassword: fake.password);
      fake.invalidateAccess();
      await sessionStore.store.write(SecureKeys.refreshToken, 'expired-refresh');
      await expectLater(accountApi.me(), throwsA(isA<ApiError>()));
    });
  });

  group('注册编排', () {
    test('send→verify→createAccount 全流程', () async {
      final challenge = await accountApi.registrationSend('new@example.com');
      expect(challenge.challengeId, 'challenge-1');
      final ticket = await accountApi.registrationVerify(
        email: 'new@example.com',
        challengeId: challenge.challengeId,
        code: '123456',
      );
      final user = await auth.createAccount(
        email: 'new@example.com',
        ticket: ticket,
        masterPassword: 'BrandNew-Pass1!',
      );
      expect(user.email, 'new@example.com');
      final dek = await sessionStore.dek();
      expect(dek!.length, 32);
      final savedEnvelope = fake.registeredKeys;
      expect(savedEnvelope, isNotNull);
      expect(savedEnvelope!['cryptoId'], await sessionStore.cryptoId());
    });
  });

  group('注销', () {
    test('清理会话材料', () async {
      await auth.login(email: fake.email, masterPassword: fake.password);
      await auth.logout();
      expect(await sessionStore.accessToken(), isNull);
      expect(await sessionStore.dek(), isNull);
    });

    test('等待令牌轮换完成后撤销新令牌，不恢复本机登录状态', () async {
      await auth.login(email: fake.email, masterPassword: fake.password);
      final gate = fake.refreshGate = Completer<void>();
      final rotating = auth.refreshTokens();
      final logout = auth.logout();
      expect(await auth.refreshTokens(), isNull);
      gate.complete();
      final tokens = await rotating;
      await logout;
      expect(fake.revokedRefreshToken, tokens!.refreshToken);
      expect(await auth.restoreSession(), isNull);
    });
  });
}

/// 最小 Admin 假实现：固定账号、Token 轮换、密钥包。
class FakeAdmin {
  final email = 'tester@example.com';
  final password = 'TestPassword1!';
  final cryptoId = '11111111-1111-4111-8111-111111111111';
  final salt = 'BwcHBwcHBwcHBwcHBwcHBw==';
  final userId = 321;

  late Uint8List dek;
  late String credential;
  late String wrappedKey;
  String? firstRefreshToken;

  int tokenSeq = 0;
  String? validRefresh;
  String? validAccess;
  Completer<void>? refreshGate;
  String? revokedRefreshToken;
  bool tamperEnvelope = false;

  /// true 时 401 返回空 body（模拟 Spring Security 资源服务器的真实行为：
  /// 仅 www-authenticate 头，无 JSON code 字段）。
  bool emptyBody401 = false;
  Map<String, dynamic>? registeredKeys;

  Future<void> prepare() async {
    credential = await MasterKeys.deriveCredential(
      password: password,
      cryptoId: cryptoId,
      salt: salt,
    );
    final wrapping = await MasterKeys.deriveWrappingKey(
      password: password,
      cryptoId: cryptoId,
      salt: salt,
    );
    dek = MasterKeys.newDek();
    wrappedKey = await MasterKeys.wrapDek(
      wrappingKey: wrapping,
      dek: dek,
      cryptoId: cryptoId,
    );
    wipe(wrapping);
  }

  void invalidateAccess() => validAccess = null;

  Map<String, dynamic> get envelope => {
        'cryptoId': cryptoId,
        'salt': salt,
        'wrappedKey': tamperEnvelope ? 'BwcH' * 20 : wrappedKey,
        'version': 2,
        'revision': 1,
      };

  Map<String, dynamic> _tokens(String access, String refresh) => {
        'accessToken': access,
        'refreshToken': refresh,
        'expiresIn': 900,
        'user': {
          'id': userId,
          'email': email,
          'storageUsed': 0,
          'storageQuota': 1073741824,
          'emailVerified': true,
          'verificationRequired': false,
        },
      };

  (String, String) _issue() {
    tokenSeq++;
    final refresh = 'refresh-$tokenSeq';
    final access = 'access-$tokenSeq';
    validRefresh = refresh;
    validAccess = access;
    firstRefreshToken ??= refresh;
    return (access, refresh);
  }

  Future<void> handle(HttpRequest req) async {
    final body = await utf8.decoder.bind(req).join();
    final data = body.isEmpty ? <String, dynamic>{} : jsonDecode(body) as Map<String, dynamic>;

    Future<void> json(int status, [Object? value]) async {
      req.response.statusCode = status;
      req.response.headers.contentType = ContentType.json;
      if (value != null) req.response.write(jsonEncode(value));
      await req.response.close();
    }

    switch ('${req.method} ${req.uri.path}') {
      case 'POST /api/auth/master/parameters':
        await json(200, {'cryptoId': cryptoId, 'salt': salt, 'revision': 1});
      case 'POST /api/auth/master/login':
        if (data['email'] != email || data['credential'] != credential) {
          await json(401, {'code': 'INVALID_CREDENTIALS', 'message': 'no'});
          return;
        }
        final (access, refresh) = _issue();
        await json(200, {'tokens': _tokens(access, refresh), 'keys': envelope});
      case 'POST /api/auth/refresh':
        if (data['refreshToken'] != validRefresh) {
          await json(401, {'code': 'INVALID_REFRESH_TOKEN', 'message': 'no'});
          return;
        }
        await refreshGate?.future;
        final (access, refresh) = _issue();
        await json(200, _tokens(access, refresh));
      case 'GET /api/auth/me':
        if (validAccess == null || req.headers.value('authorization') != 'Bearer $validAccess') {
          if (emptyBody401) {
            req.response.statusCode = 401;
            await req.response.close();
            return;
          }
          await json(401, {'code': 'UNAUTHENTICATED', 'message': 'no'});
          return;
        }
        await json(200, {
          'id': userId,
          'email': email,
          'storageUsed': 0,
          'storageQuota': 1073741824,
          'emailVerified': true,
          'verificationRequired': false,
        });
      case 'POST /api/auth/master/registration/send':
        await json(200, {
          'challengeId': 'challenge-1',
          'expiresAt': '2026-10-31T03:10:00Z',
          'retryAfterSeconds': 60,
        });
      case 'POST /api/auth/master/registration/verify':
        await json(200, {'ticket': 'ticket-1'});
      case 'POST /api/auth/master/register':
        registeredKeys = data['keys'] as Map<String, dynamic>;
        final (access, refresh) = _issue();
        final tokens = _tokens(access, refresh);
        tokens['user'] = {
          'id': userId + 1,
          'email': data['email'],
          'storageUsed': 0,
          'storageQuota': 1073741824,
          'emailVerified': true,
          'verificationRequired': false,
        };
        await json(200, {'tokens': tokens, 'keys': registeredKeys});
      case 'POST /api/auth/logout':
        revokedRefreshToken = data['refreshToken'] as String?;
        await json(200);
      default:
        await json(404, {'code': 'NOT_FOUND', 'message': 'no'});
    }
  }
}

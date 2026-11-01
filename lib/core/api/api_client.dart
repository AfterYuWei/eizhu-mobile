import 'package:dio/dio.dart';

import 'errors.dart';
import 'token_store.dart';

/// 固定正式服务 origin（API.md §2）。不使用其他环境地址。
const String apiBaseUrl = 'https://eizhu.yuweinfo.com';

/// 不做认证重试的请求标记（如 /push：401 后须按 requestId 查询结果而非盲目重发）。
const String kNoAuthRetry = 'no_auth_retry';

/// 鉴权拦截器：注入 Bearer；受保护路径收到 401 时单飞刷新并重试一次。
///
/// 注意不能以响应体 code 判定：服务器（Spring Security 资源服务器）对
/// 无效/过期 token 返回**空 body 401**（仅 www-authenticate 头），body 无
/// UNAUTHENTICATED 可解析；漏判会导致刷新永不触发、应用僵死在登录态。
///
/// 客户端全局 `validateStatus < 600`，因此非 2xx 走 [onResponse] 而非 onError；
/// 网络层异常（断连等）在 onError 中直接放行，由调用方按网络错误处理。
class AuthInterceptor extends Interceptor {
  final SessionStore session;
  final Future<TokenResponse?> Function() refresh;

  bool _refreshing = false;

  AuthInterceptor({required this.session, required this.refresh});

  static const Set<String> _publicPaths = {
    '/api/auth/refresh',
    '/api/auth/master/parameters',
    '/api/auth/master/login',
    '/api/auth/master/register',
    '/api/auth/master/registration/send',
    '/api/auth/master/registration/verify',
  };

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!_publicPaths.contains(options.path)) {
      final token = await session.accessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) async {
    final options = response.requestOptions;
    final isProtected = !_publicPaths.contains(options.path);
    final authError = response.statusCode == 401;
    final alreadyRetried = options.extra['__auth_retried'] == true;
    final noRetry = options.extra[kNoAuthRetry] == true;

    if (!isProtected || !authError || alreadyRetried || noRetry) {
      handler.next(response);
      return;
    }

    // 单飞：并发 401 只触发一次刷新；期间其他请求按原 401 返回由上层重试。
    TokenResponse? refreshed;
    if (!_refreshing) {
      _refreshing = true;
      try {
        refreshed = await refresh();
      } on ApiError {
        refreshed = null;
      } finally {
        _refreshing = false;
      }
    }

    if (refreshed == null) {
      // 刷新失败（含 INVALID_REFRESH_TOKEN）：交给上层要求重新登录。
      handler.next(response);
      return;
    }

    // 重试原请求一次（fetch 会再次走 onRequest 注入新 token）。
    try {
      options.extra['__auth_retried'] = true;
      final retryDio = Dio(BaseOptions(
        baseUrl: options.baseUrl,
        validateStatus: (status) => status != null && status < 600,
        followRedirects: false,
        maxRedirects: 0,
      ));
      retryDio.interceptors.add(_RetryAuthInjector(refreshed.accessToken));
      final retryResponse = await retryDio.fetch<dynamic>(options);
      handler.resolve(retryResponse);
    } on DioException {
      handler.next(response);
    }
  }
}

/// 重试请求的注入器：使用刷新后的 token，不做二次刷新。
class _RetryAuthInjector extends Interceptor {
  final String token;

  _RetryAuthInjector(this.token);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }
}

/// 统一 API 客户端工厂。[baseUrl] 仅供测试注入本地假服务器。
Dio buildDio({
  required SessionStore session,
  required Future<TokenResponse?> Function() refresh,
  String? baseUrl,
}) {
  final dio = Dio(BaseOptions(
    baseUrl: baseUrl ?? apiBaseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 60),
    sendTimeout: const Duration(seconds: 30),
    headers: {'Accept': 'application/json'},
    // 错误状态也返回响应体，由调用方解析 {code,message}。
    validateStatus: (status) => status != null && status < 600,
    // 不跟随重定向（协议要求不跨 origin 跟随）。
    followRedirects: false,
    maxRedirects: 0,
  ));
  dio.interceptors.add(AuthInterceptor(session: session, refresh: refresh));
  return dio;
}

/// 统一把 DioException 归一为 [ApiError]。
ApiError toApiError(Object error) {
  if (error is ApiError) return error;
  if (error is DioException) {
    final response = error.response;
    if (response != null) {
      return ApiError.fromStatus(response.statusCode ?? 0, response.data);
    }
    return ApiError(0, 'NETWORK', '网络不可用或连接中断');
  }
  return ApiError(0, 'UNKNOWN', '未知错误');
}

/// 服务端错误（API.md §2）：以 `code` + HTTP 状态驱动处理流程，message 仅供展示。
class ApiError implements Exception {
  final int status;
  final String code;
  final String message;

  const ApiError(this.status, this.code, this.message);

  bool get isUnauthenticated => status == 401 && (code == 'UNAUTHENTICATED' || code == 'INVALID_CREDENTIALS');

  bool get isRetryable => status >= 500 || status == 429;

  @override
  String toString() => 'ApiError($status, $code): $message';

  /// 从 dio 响应体解析 `{code, message}`；解析失败用 HTTP 标准短语。
  static ApiError fromStatus(int status, dynamic body) {
    if (body is Map) {
      final code = body['code'];
      final message = body['message'];
      if (code is String && code.isNotEmpty) {
        return ApiError(status, code, message is String ? message : code);
      }
    }
    return ApiError(status, 'HTTP_$status', '请求失败（HTTP $status）');
  }
}

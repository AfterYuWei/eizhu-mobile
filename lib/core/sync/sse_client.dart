import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';

/// SSE 解析器（移植桌面 `sync/sse.ts`）：
/// 仅认 `ready`/`change` 事件且 data 含安全整数 seq；仅作唤醒信号。
class SseHints {
  final void Function(int seq) onWake;
  final _BytesBuilder _buffer = _BytesBuilder();
  static const int maxBufferBytes = 65536;

  SseHints(this.onWake);

  /// 喂入流式字节；事件不完整时缓冲，解析失败抛 FormatException。
  void feed(List<int> bytes) {
    _buffer.add(bytes);
    if (_buffer.length > maxBufferBytes) {
      throw const FormatException('SSE 缓冲超限');
    }
    // 以空行分隔事件；兼容 \r\n 与 \n。
    final data = _buffer.take();
    var consumed = 0;
    while (true) {
      final idx = _findEventEnd(data, consumed);
      if (idx == null) break;
      final chunk = utf8.decode(data.sublist(consumed, idx.end), allowMalformed: false);
      consumed = idx.next;
      _dispatch(chunk);
    }
    if (consumed > 0) {
      _buffer.drainFront(consumed);
    }
  }

  ({int end, int next})? _findEventEnd(List<int> data, int start) {
    for (var i = start; i < data.length; i++) {
      if (data[i] != 0x0A) continue;
      // `\n\n`
      if (i + 1 < data.length && data[i + 1] == 0x0A) {
        return (end: i, next: i + 2);
      }
      // `\n\r\n`（同时覆盖 `\r\n\r\n` 分隔）。
      if (i + 2 < data.length && data[i + 1] == 0x0D && data[i + 2] == 0x0A) {
        return (end: i, next: i + 3);
      }
    }
    return null;
  }

  void _dispatch(String chunk) {
    String? event;
    final dataLines = <String>[];
    for (final line in chunk.split('\n')) {
      final clean = line.endsWith('\r') ? line.substring(0, line.length - 1) : line;
      if (clean.startsWith('event:')) {
        event = clean.substring(6).trim();
      } else if (clean.startsWith('data:')) {
        dataLines.add(clean.substring(5).trim());
      }
    }
    if (event != 'ready' && event != 'change') return; // heartbeat/未知事件不唤醒。
    if (dataLines.isEmpty) throw const FormatException('SSE 事件缺少 data');
    final body = jsonDecode(dataLines.join('\n'));
    if (body is! Map) throw const FormatException('SSE data 不是对象');
    final seq = body['seq'];
    if (seq is! int || seq < 0 || seq > 9007199254740991) {
      throw const FormatException('SSE seq 无效');
    }
    onWake(seq);
  }
}

/// SSE 长连接客户端：Bearer 放请求头、指数退避 1s→60s、断线由游标补拉兜底。
class SseClient {
  final Dio dio;
  final Future<String?> Function() tokenProvider;
  final void Function(int seq) onWake;

  CancelToken? _connection;
  int _backoffSeconds = 1;
  static const int maxBackoffSeconds = 60;

  SseClient({required this.dio, required this.tokenProvider, required this.onWake});

  void start() {
    if (_connection != null) return;
    final connection = _connection = CancelToken();
    unawaited(
      _run(connection).whenComplete(() {
        if (identical(_connection, connection)) _connection = null;
      }),
    );
  }

  void stop() {
    _connection?.cancel();
    _connection = null;
  }

  Future<void> _run(CancelToken connection) async {
    while (!connection.isCancelled) {
      final hints = SseHints((seq) {
        _backoffSeconds = 1;
        onWake(seq);
      });
      try {
        final token = await tokenProvider();
        if (token == null || connection.isCancelled) return;
        final response = await dio.get<ResponseBody>(
          '/api/sync/v2/events',
          cancelToken: connection,
          options: Options(
            headers: {
              'Accept': 'text/event-stream',
              'Authorization': 'Bearer $token',
            },
            responseType: ResponseType.stream,
            // SSE 长连接放宽读超时。
            receiveTimeout: const Duration(minutes: 30),
          ),
        );
        final stream = response.data!.stream;
        await for (final chunk in stream) {
          if (connection.isCancelled) return;
          hints.feed(chunk);
        }
        // 服务端正常结束（token 过期/账号状态变化）：稍后重连。
      } on DioException catch (e) {
        if (connection.isCancelled) return;
        // 401：token 过期，等待刷新后重连。
        if (e.response?.statusCode == 401) {
          await Future<void>.delayed(const Duration(seconds: 2));
          continue;
        }
      } on FormatException {
        // 协议异常：直接重连。
      } catch (_) {
        if (connection.isCancelled) return;
      }
      // 指数退避。
      await Future<void>.delayed(Duration(seconds: _backoffSeconds));
      _backoffSeconds = min(_backoffSeconds * 2, maxBackoffSeconds);
    }
  }
}

class _BytesBuilder {
  final List<int> _data = [];

  int get length => _data.length;

  void add(List<int> bytes) => _data.addAll(bytes);

  List<int> take() => _data;

  void drainFront(int count) => _data.removeRange(0, count);
}

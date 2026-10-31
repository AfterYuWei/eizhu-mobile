import 'dart:convert';

import 'package:eizhu_mobile/core/sync/sse_client.dart';
import 'package:flutter_test/flutter_test.dart';

/// SSE 解析器验收（对齐桌面 sse.ts 协议测试）。
void main() {
  test('逐字节喂入：CRLF/LF 混合仅唤醒 ready/change', () {
    var wakes = 0;
    final seen = <int>[];
    final parser = SseHints((seq) {
      wakes++;
      seen.add(seq);
    });
    const payload =
        ': 心跳\r\nevent: ready\r\ndata: {"seq":4}\r\n\r\nevent: heartbeat\ndata: {}\n\nevent: change\ndata: {"seq":5}\n\n';
    for (final byte in utf8.encode(payload)) {
      parser.feed([byte]);
    }
    expect(wakes, 2);
    expect(seen, [4, 5]);
  });

  test('整块喂入', () {
    var wakes = 0;
    final parser = SseHints((_) => wakes++);
    parser.feed(utf8.encode('event: ready\ndata: {"seq":10}\n\n'));
    parser.feed(utf8.encode('event: change\r\ndata: {"seq":11}\r\n\r\n'));
    expect(wakes, 2);
  });

  test('非安全整数 seq 拒绝', () {
    final parser = SseHints((_) => fail('不应唤醒'));
    expect(
      () => parser.feed(utf8.encode('event: change\ndata: {"seq":9007199254740992}\n\n')),
      throwsA(isA<FormatException>()),
    );
  });

  test('缓冲超限拒绝', () {
    final parser = SseHints((_) {});
    expect(
      () => parser.feed(utf8.encode('data: ${'x' * 70000}\n')),
      throwsA(isA<FormatException>()),
    );
  });

  test('心跳与未知事件不唤醒', () {
    var wakes = 0;
    final parser = SseHints((_) => wakes++);
    parser.feed(utf8.encode('event: heartbeat\ndata: {"time":"2026-10-31T03:00:15Z"}\n\n'));
    parser.feed(utf8.encode('event: unknown\ndata: {"seq":3}\n\n'));
    expect(wakes, 0);
  });

  test('跨块分片重组', () {
    var wakes = 0;
    final parser = SseHints((_) => wakes++);
    final bytes = utf8.encode('event: ready\ndata: {"seq":42}\n\n');
    parser.feed(bytes.sublist(0, 10));
    parser.feed(bytes.sublist(10, 25));
    parser.feed(bytes.sublist(25));
    expect(wakes, 1);
  });
}

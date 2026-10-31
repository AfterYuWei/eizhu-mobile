import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:eizhu_mobile/core/sync/wire.dart';

/// 合成同步对端：桌面 `sync/fixture.ts` 的 Dart 移植，仅用于验收测试。
///
/// 语义与 TS 版一致：revision CAS、requestId 幂等（同正文回放、异正文拒绝）、
/// 快照固定水位、changes 分页、CURSOR_EXPIRED、丢响应/断连模拟。
class SyncFixture {
  int seq = 0;
  int epoch = 1;
  Map<String, dynamic>? envelope;
  final Map<String, WireItem> items = {};
  final Map<String, ({String body, Map<String, dynamic> batch})> requests = {};
  final List<Map<String, dynamic>> batches = [];
  final List<String> requestBodies = [];
  final Map<String, ({List<WireItem> items, int seq, int epoch})> snapshots = {};
  int pageSize = 100;
  int snapshotPageSize = 200;
  int expiredBefore = 0;
  bool offline = false;
  bool dropNextPush = false;
  bool dropBeforePush = false;
  String denyCode = '';
  final _notified = StreamController<void>.broadcast();

  Stream<void> get notifications => _notified.stream;

  late final HttpServer server;
  int hitCount(String route) => _counters[route] ?? 0;
  final Map<String, int> _counters = {};

  void clearCounters() => _counters.clear();

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      if (offline) {
        req.response.statusCode = 503;
        await req.response.close();
        return;
      }
      final body = await utf8.decoder.bind(req).join();
      await _handle(req, body);
    });
  }

  Future<void> stop() async {
    await server.close(force: true);
    await _notified.close();
  }

  String get baseUrl => 'http://127.0.0.1:${server.port}';

  Future<void> _handle(HttpRequest req, String body) async {
    final path = req.uri.path;
    final route = path.replaceAll('/api/sync/v2/', '').split('?').first;
    final method = req.method;
    _counters[route] = (_counters[route] ?? 0) + 1;

    Future<void> json(int status, [Object? value]) async {
      req.response.statusCode = status;
      req.response.headers.contentType = ContentType.json;
      if (value != null) req.response.write(jsonEncode(value));
      await req.response.close();
    }

    (int, String) err(int status, String code) => (status, code);

    if (denyCode.isNotEmpty) {
      final (status, code) = err(denyCode == 'RATE_LIMITED' ? 429 : 403, denyCode);
      await json(status, {'code': code, 'message': 'SYNTHETIC-RAW-ERROR-MUST-NOT-LEAK'});
      return;
    }

    switch ((method, route)) {
      case ('GET', 'capabilities'):
        await json(200, {'protocol': 2, 'seq': seq, 'epoch': epoch, 'keysReady': envelope != null});
      case ('POST', 'devices'):
        await json(200, jsonDecode(body));
      case ('POST', 'snapshots'):
        final snapshotId = 'snap-${snapshots.length + 1}';
        final snapshot = (
          items: items.values.map(_cloneWire).toList(),
          seq: seq,
          epoch: epoch,
        );
        snapshots[snapshotId] = snapshot;
        await json(200, {'snapshotId': snapshotId, 'seq': seq, 'epoch': epoch, 'count': snapshot.items.length});
      default:
        if (route.startsWith('snapshots/')) {
          final id = route.substring('snapshots/'.length);
          final snapshot = snapshots[id];
          if (snapshot == null) {
            await json(404, {'code': 'SNAPSHOT_EXPIRED', 'message': 'no'});
            return;
          }
          final offset = int.tryParse(req.uri.queryParameters['offset'] ?? '0') ?? 0;
          final end = offset + snapshotPageSize > snapshot.items.length
              ? snapshot.items.length
              : offset + snapshotPageSize;
          final slice = snapshot.items.sublist(offset.clamp(0, snapshot.items.length), end.clamp(0, snapshot.items.length));
          await json(200, {
            'items': [for (final w in slice) w.toAckJson()],
            'offset': end,
            'hasMore': end < snapshot.items.length,
          });
          return;
        }
        if ((method, route) == ('GET', 'changes')) {
          final after = int.tryParse(req.uri.queryParameters['after'] ?? '0') ?? 0;
          final untilParam = int.tryParse(req.uri.queryParameters['until'] ?? '') ?? 0;
          final upper = untilParam <= 0 ? seq : (untilParam > seq ? seq : untilParam);
          if (after < expiredBefore) {
            await json(409, {'code': 'CURSOR_EXPIRED', 'message': 'no'});
            return;
          }
          final selected = batches.where((b) => b['seq'] as int > after && (b['seq'] as int) <= upper).take(pageSize).toList();
          final cursor = selected.isEmpty ? upper : selected.last['seq'] as int;
          await json(200, {
            'batches': selected,
            'cursor': cursor,
            'until': upper,
            'hasMore': cursor < upper,
          });
          return;
        }
        if (route.startsWith('requests/')) {
          final id = route.substring('requests/'.length);
          final previous = requests[id];
          if (previous == null) {
            await json(404, {'code': 'REQUEST_NOT_FOUND', 'message': 'no'});
            return;
          }
          await json(200, previous.batch);
          return;
        }
        if ((method, route) == ('POST', 'push')) {
          requestBodies.add(body);
          if (dropBeforePush) {
            dropBeforePush = false;
            req.response.statusCode = 500;
            await req.response.close(); // 模拟连接中断（异常响应）。
            return;
          }
          final push = jsonDecode(body) as Map<String, dynamic>;
          final requestId = push['requestId'] as String;
          final previous = requests[requestId];
          if (previous != null) {
            if (body == previous.body) {
              await json(200, previous.batch);
            } else {
              await json(409, {'code': 'REQUEST_REUSED', 'message': 'no'});
            }
            return;
          }
          if (envelope == null) {
            await json(409, {'code': 'KEY_REQUIRED', 'message': 'no'});
            return;
          }
          if (push['epoch'] != epoch) {
            await json(409, {'code': 'EPOCH_CHANGED', 'message': 'no'});
            return;
          }
          final expectedSeq = push['expectedSeq'];
          if (expectedSeq != null && expectedSeq != seq) {
            await json(409, {'code': 'WATERMARK_CHANGED', 'message': 'no'});
            return;
          }
          if (push['replace'] == true) {
            final pushedKeys = {
              for (final raw in push['items'] as List)
                '${(raw as Map<String, dynamic>)['itemType']}:${raw['itemId']}'
            };
            if (items.keys.any((k) => !pushedKeys.contains(k))) {
              await json(409, {'code': 'INVALID_REPLACEMENT', 'message': 'no'});
              return;
            }
          }
          for (final raw in push['items'] as List) {
            final item = raw as Map<String, dynamic>;
            final key = '${item['itemType']}:${item['itemId']}';
            final remote = items[key];
            if ((remote?.revision ?? 0) != item['baseRevision']) {
              await json(409, {'code': 'ITEM_CONFLICT', 'message': 'no'});
              return;
            }
          }
          seq++;
          if (push['replace'] == true) epoch++;
          final ackItems = <Map<String, dynamic>>[];
          for (final raw in push['items'] as List) {
            final item = Map<String, dynamic>.of(raw as Map<String, dynamic>);
            item.remove('epoch');
            ackItems.add(item);
            items['${item['itemType']}:${item['itemId']}'] =
                WireItem.fromJson(item..['epoch'] = epoch);
          }
          final batch = {
            'requestId': requestId,
            'deviceId': push['deviceId'],
            'seq': seq,
            'epoch': epoch,
            'items': ackItems,
          };
          requests[requestId] = (body: body, batch: batch);
          batches.add(batch);
          _notified.add(null);
          if (dropNextPush) {
            dropNextPush = false;
            // 模拟响应丢失：服务端已提交但客户端未收到。
            req.response.statusCode = 500;
            await req.response.close();
            return;
          }
          await json(200, batch);
          return;
        }
        await json(404, {'code': 'NOT_FOUND', 'message': 'no'});
    }
  }

  WireItem _cloneWire(WireItem w) => WireItem(
        itemType: w.itemType,
        itemId: w.itemId,
        revision: w.revision,
        baseRevision: w.baseRevision,
        generation: w.generation,
        deleted: w.deleted,
        payload: w.payload,
        keyVersion: w.keyVersion,
        epoch: w.epoch,
      );

  /// 直接注入一条远端变更（模拟其他设备写入）。
  void addRemoteChange(WireItem wire) {
    seq++;
    final stored = WireItem(
      itemType: wire.itemType,
      itemId: wire.itemId,
      revision: wire.revision,
      baseRevision: wire.baseRevision,
      generation: wire.generation,
      deleted: wire.deleted,
      payload: wire.payload,
      keyVersion: wire.keyVersion,
      epoch: epoch,
    );
    items['${wire.itemType.wire}:${wire.itemId}'] = stored;
    final batch = {
      'requestId': 'remote-\$seq',
      'deviceId': 'other-device',
      'seq': seq,
      'epoch': epoch,
      'items': [stored.toAckJson()],
    };
    batches.add(batch);
    _notified.add(null);
  }
}

import 'dart:convert';

import 'package:dio/dio.dart';

import '../api/api_client.dart';
import '../api/errors.dart';
import 'wire.dart';

/// 同步 v2 API 封装（API.md §5/§6）。全部路径要求 Bearer。
class SyncApi {
  final Dio dio;

  SyncApi(this.dio);

  static const String basePath = '/api/sync/v2';

  Future<Map<String, dynamic>> _map(Response<Map<String, dynamic>?> res) async {
    final status = res.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      throw ApiError.fromStatus(status, res.data);
    }
    final data = res.data;
    if (data == null) throw ApiError(status, 'EMPTY_RESPONSE', '响应缺少内容');
    return data;
  }

  /// GET /capabilities。
  Future<Capabilities> capabilities() async {
    final res = await dio.get<Map<String, dynamic>>('$basePath/capabilities');
    return Capabilities.fromJson(await _map(res));
  }

  /// POST /devices。
  Future<void> registerDevice(String deviceId) async {
    final res = await dio.post<Map<String, dynamic>>(
      '$basePath/devices',
      data: {'deviceId': deviceId},
    );
    await _map(res);
  }

  /// POST /snapshots。
  Future<({String snapshotId, int seq, int epoch, int count})> createSnapshot() async {
    final res = await dio.post<Map<String, dynamic>>(
      '$basePath/snapshots',
      data: const {},
    );
    final body = await _map(res);
    final snapshotId = body['snapshotId'];
    final seq = body['seq'];
    final epoch = body['epoch'];
    final count = body['count'];
    if (snapshotId is! String) throw const SyncWireException('snapshotId 无效');
    if (seq is! int || epoch is! int || count is! int) {
      throw const SyncWireException('快照响应字段无效');
    }
    return (snapshotId: snapshotId, seq: seq, epoch: epoch, count: count);
  }

  /// GET /snapshots/{id}?offset=…
  Future<SnapshotPage> snapshotPage(String snapshotId, int offset) async {
    final res = await dio.get<Map<String, dynamic>>(
      '$basePath/snapshots/$snapshotId',
      queryParameters: {'offset': offset},
    );
    final body = await _map(res);
    final items = body['items'];
    final next = body['offset'];
    if (items is! List) throw const SyncWireException('快照页缺少 items');
    if (next is! int) throw const SyncWireException('快照页缺少 offset');
    return SnapshotPage(
      items: items.map((e) => WireItem.fromJson(e as Map<String, dynamic>)).toList(),
      offset: next,
      hasMore: body['hasMore'] == true,
    );
  }

  /// GET /changes?after=…&until=…
  Future<ChangesPage> changes({required int after, int until = 0}) async {
    final res = await dio.get<Map<String, dynamic>>(
      '$basePath/changes',
      queryParameters: {'after': after, 'until': until},
    );
    final body = await _map(res);
    final batches = body['batches'];
    final cursor = body['cursor'];
    final untilValue = body['until'];
    if (batches is! List) throw const SyncWireException('changes 缺少 batches');
    if (cursor is! int || untilValue is! int) {
      throw const SyncWireException('changes 缺少游标');
    }
    return ChangesPage(
      batches: batches.map((e) => ChangeBatch.fromJson(e as Map<String, dynamic>)).toList(),
      cursor: cursor,
      until: untilValue,
      hasMore: body['hasMore'] == true,
    );
  }

  /// POST /push。发送冻结的逐字节请求体；失败由调用方按 code 处理。
  Future<PushAck> push(Map<String, Object?> requestBody) async {
    final res = await dio.post<Map<String, dynamic>>(
      '$basePath/push',
      data: requestBody,
      options: Options(extra: {kNoAuthRetry: true}),
    );
    return PushAck.fromJson(await _map(res));
  }

  /// GET /requests/{requestId}。404 REQUEST_NOT_FOUND 表示尚未提交。
  Future<PushAck?> requestResult(String requestId) async {
    final res = await dio.get<Map<String, dynamic>>(
      '$basePath/requests/$requestId',
      options: Options(extra: {kNoAuthRetry: true}),
    );
    final status = res.statusCode ?? 0;
    if (status == 404) return null;
    return PushAck.fromJson(await _map(res));
  }
}

/// 冻结 push 请求体（生成时锁定字段顺序与内容，保证逐字节重发）。
class FrozenPushBody {
  final String requestId;
  final String deviceId;
  final int epoch;
  final int expectedSeq;
  final bool replace;
  final List<WireItem> items;

  const FrozenPushBody({
    required this.requestId,
    required this.deviceId,
    required this.epoch,
    required this.expectedSeq,
    required this.replace,
    required this.items,
  });

  Map<String, Object?> toJson() => {
        'requestId': requestId,
        'deviceId': deviceId,
        'epoch': epoch,
        'expectedSeq': expectedSeq,
        'replace': replace,
        'items': items.map((i) => i.toPushJson()).toList(),
      };

  String encoded() => jsonEncode(toJson());
}

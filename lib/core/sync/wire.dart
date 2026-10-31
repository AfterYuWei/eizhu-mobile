import '../crypto/item_cipher.dart';
import '../models/entities.dart';

/// 线路条目（API.md §6.3/§6.5 的 items 元素）。
class WireItem {
  final ItemType itemType;
  final String itemId;
  final int revision;
  final int? baseRevision; // push 请求中必填；ack/changes 中由服务端回显
  final int? generation;
  final bool deleted;
  final String payload;
  final int keyVersion;
  final int? epoch; // changes/snapshot 条目所属 epoch；push 请求不携带

  const WireItem({
    required this.itemType,
    required this.itemId,
    required this.revision,
    this.baseRevision,
    this.generation,
    required this.deleted,
    required this.payload,
    this.keyVersion = ItemCipher.keyVersion,
    this.epoch,
  });

  factory WireItem.fromJson(Map<String, dynamic> json) {
    final itemType = json['itemType'];
    final itemId = json['itemId'];
    final revision = json['revision'];
    final payload = json['payload'];
    if (itemType is! String) throw const SyncWireException('itemType 缺失');
    if (itemId is! String || itemId.isEmpty) throw const SyncWireException('itemId 缺失');
    if (revision is! int) throw const SyncWireException('revision 缺失');
    if (payload is! String) throw const SyncWireException('payload 缺失');
    return WireItem(
      itemType: ItemType.fromWire(itemType),
      itemId: itemId,
      revision: revision,
      baseRevision: json['baseRevision'] is int ? json['baseRevision'] as int : null,
      generation: json['generation'] is int ? json['generation'] as int : null,
      deleted: json['deleted'] == true,
      payload: payload,
      keyVersion: json['keyVersion'] is int ? json['keyVersion'] as int : ItemCipher.keyVersion,
      epoch: json['epoch'] is int ? json['epoch'] as int : null,
    );
  }

  Map<String, dynamic> toPushJson() => {
        'itemType': itemType.wire,
        'itemId': itemId,
        'baseRevision': baseRevision!,
        'revision': revision,
        'generation': generation!,
        'deleted': deleted,
        'payload': payload,
        'keyVersion': keyVersion,
      };

  Map<String, dynamic> toAckJson() => {
        'itemType': itemType.wire,
        'itemId': itemId,
        'baseRevision': baseRevision,
        'revision': revision,
        'generation': generation,
        'deleted': deleted,
        'payload': payload,
        'keyVersion': keyVersion,
      };
}

class SyncWireException implements Exception {
  final String message;

  const SyncWireException(this.message);

  @override
  String toString() => 'SyncWireException: $message';
}

/// GET /api/sync/v2/capabilities 响应。
class Capabilities {
  final int protocol;
  final int seq;
  final int epoch;
  final bool keysReady;

  const Capabilities({
    required this.protocol,
    required this.seq,
    required this.epoch,
    required this.keysReady,
  });

  factory Capabilities.fromJson(Map<String, dynamic> json) {
    final protocol = json['protocol'];
    final seq = json['seq'];
    final epoch = json['epoch'];
    if (protocol is! int) throw const SyncWireException('protocol 无效');
    if (seq is! int || seq < 0) throw const SyncWireException('seq 无效');
    if (epoch is! int || epoch < 1) throw const SyncWireException('epoch 无效');
    if (protocol != 2) throw SyncWireException('服务端协议版本 $protocol 不受支持');
    return Capabilities(
      protocol: protocol,
      seq: seq,
      epoch: epoch,
      keysReady: json['keysReady'] == true,
    );
  }
}

/// 快照页（API.md §6.3）。
class SnapshotPage {
  final List<WireItem> items;
  final int offset;
  final bool hasMore;

  const SnapshotPage({required this.items, required this.offset, required this.hasMore});
}

/// changes 批次。
class ChangeBatch {
  final String requestId;
  final String deviceId;
  final int seq;
  final int epoch;
  final List<WireItem> items;

  const ChangeBatch({
    required this.requestId,
    required this.deviceId,
    required this.seq,
    required this.epoch,
    required this.items,
  });

  factory ChangeBatch.fromJson(Map<String, dynamic> json) {
    final requestId = json['requestId'];
    final seq = json['seq'];
    final epoch = json['epoch'];
    final items = json['items'];
    if (requestId is! String) throw const SyncWireException('批次缺少 requestId');
    if (seq is! int) throw const SyncWireException('批次缺少 seq');
    if (epoch is! int) throw const SyncWireException('批次缺少 epoch');
    if (items is! List) throw const SyncWireException('批次缺少 items');
    return ChangeBatch(
      requestId: requestId,
      deviceId: json['deviceId'] is String ? json['deviceId'] as String : '',
      seq: seq,
      epoch: epoch,
      items: items.map((e) => WireItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

/// changes 分页响应。
class ChangesPage {
  final List<ChangeBatch> batches;
  final int cursor;
  final int until;
  final bool hasMore;

  const ChangesPage({
    required this.batches,
    required this.cursor,
    required this.until,
    required this.hasMore,
  });
}

/// push 响应（已提交批次）。
class PushAck {
  final String requestId;
  final String deviceId;
  final int seq;
  final int epoch;
  final List<WireItem> items;

  const PushAck({
    required this.requestId,
    required this.deviceId,
    required this.seq,
    required this.epoch,
    required this.items,
  });

  factory PushAck.fromJson(Map<String, dynamic> json) {
    final requestId = json['requestId'];
    final seq = json['seq'];
    final epoch = json['epoch'];
    final items = json['items'];
    if (requestId is! String) throw const SyncWireException('ack 缺少 requestId');
    if (seq is! int) throw const SyncWireException('ack 缺少 seq');
    if (epoch is! int) throw const SyncWireException('ack 缺少 epoch');
    if (items is! List) throw const SyncWireException('ack 缺少 items');
    return PushAck(
      requestId: requestId,
      deviceId: json['deviceId'] is String ? json['deviceId'] as String : '',
      seq: seq,
      epoch: epoch,
      items: items.map((e) => WireItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

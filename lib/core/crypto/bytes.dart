import 'dart:convert';
import 'dart:typed_data';

/// 字节工具：UTF-8、严格标准 Base64、拼接与擦除。
///
/// 协议兼容性约定（API.md §2/§4）：所有 Base64 均为标准字母表带填充；
/// 服务端与桌面端会做“解码后重编码必须逐字符相等”的回环校验，
/// 因此这里拒绝 URL-safe 变体与缺失填充。
Uint8List utf8Bytes(String value) => Uint8List.fromList(utf8.encode(value));

/// UTF-8 解码，非法序列抛 FormatException（对应 TextDecoder fatal:true）。
String utf8Text(List<int> bytes) => utf8.decode(bytes, allowMalformed: false);

/// 标准 Base64 编码（带填充）。
String b64(List<int> bytes) => base64.encode(bytes);

/// 严格解码标准 Base64：非法字符或非标准变体抛 FormatException。
Uint8List b64Strict(String encoded) {
  final bytes = base64.decode(encoded);
  if (base64.encode(bytes) != encoded) {
    throw const FormatException('非标准 Base64 编码');
  }
  return Uint8List.fromList(bytes);
}

Uint8List concat(List<List<int>> parts) {
  final out = BytesBuilder(copy: false);
  for (final part in parts) {
    out.add(part);
  }
  return out.takeBytes();
}

/// 用后擦除敏感字节。
void wipe(List<int> bytes) {
  for (var i = 0; i < bytes.length; i++) {
    bytes[i] = 0;
  }
}

/// 定长比较，避免时序泄露。
bool constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

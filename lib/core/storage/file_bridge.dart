import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 原生文件选择与导出通道封装（iOS UIDocumentPicker / Android SAF）。
class NativeFileBridge {
  static const MethodChannel _channel = MethodChannel('eizhu/files');

  /// 让用户从系统文件选择器挑选一个文件；返回临时副本路径与文件名。
  /// 调用方使用完毕后需调用 [PickedNativeFile.cleanup] 清理临时目录。
  static Future<PickedNativeFile?> pickFile() async {
    final result = await _channel.invokeMapMethod<String, dynamic>('pick');
    if (result == null) return null;
    final path = result['path'] as String?;
    final name = result['name'] as String?;
    if (path == null || path.isEmpty) return null;
    return PickedNativeFile(
      file: File(path),
      name: (name == null || name.isEmpty) ? p.basename(path) : name,
    );
  }

  /// 将文本内容写入临时文件后通过系统保存对话框导出。
  static Future<String?> exportText({
    required String filename,
    required String content,
  }) async {
    Directory? temporary;
    try {
      final root = await getTemporaryDirectory();
      temporary = await root.createTemp('eizhu-export-');
      final file = File(p.join(temporary.path, filename));
      await file.writeAsString(content);
      return await _channel.invokeMethod<String>('export', {
        'source': file.path,
      });
    } finally {
      try {
        await temporary?.delete(recursive: true);
      } on FileSystemException catch (error) {
        debugPrint('[files] export cleanup: ${error.osError?.errorCode}');
      }
    }
  }
}

class PickedNativeFile {
  const PickedNativeFile({required this.file, required this.name});

  final File file;
  final String name;

  Future<void> cleanup() async {
    try {
      final parent = file.parent;
      if (p.basename(parent.path).startsWith('eizhu-import-')) {
        await parent.delete(recursive: true);
      }
    } on FileSystemException catch (error) {
      debugPrint('[files] import cleanup: ${error.osError?.errorCode}');
    }
  }
}

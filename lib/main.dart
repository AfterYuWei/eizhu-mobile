import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';

/// 终端等宽字体先于 runApp 预载：xterm 首帧若遇字体未就绪，会按临时度量
/// 估算行列，字体加载后触发 reflow，缓冲区多出幻影填充行、stick-to-bottom
/// 过滚动裁掉首行。web 端同类终端（xterm.js 系）的通行解法即字体先 load
/// 再创建终端，这里同理。资产字体本地加载仅几十毫秒；失败只回退系统等宽
/// 字体，不应阻塞启动。
Future<void> _preloadTerminalFonts() async {
  final loader = FontLoader('JetBrainsMono')
    ..addFont(rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/JetBrainsMono-Medium.ttf'));
  await loader.load();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  try {
    await _preloadTerminalFonts();
  } catch (e) {
    debugPrint('终端字体预载失败（回退系统等宽字体）: $e');
  }
  runApp(const ProviderScope(child: EizhuApp()));
}

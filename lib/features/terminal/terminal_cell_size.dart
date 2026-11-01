import 'dart:ui' show ParagraphBuilder, ParagraphConstraints;

import 'package:flutter/widgets.dart';
import 'package:xterm/ui.dart';

/// xterm 单元格尺寸的页面侧精确度量。
///
/// 与 xterm 内部 TerminalPainter._measureCharSize 完全同算法：用字体样式
/// 排版 10 个 'm'，取 maxIntrinsicWidth/10 × 段落高。页面据此估算行列并
/// 把 TerminalView 高度取整为行高整数倍；度量必须与 xterm 一致，两侧行列
/// 才不会打架。
///
/// 前提：字体已在 main() 经 FontLoader 预载——度量落在真实字体上，不存在
/// 「临时度量 → reflow」阶段（幻影填充行的根源）。
class TerminalCellSize {
  const TerminalCellSize._(this.width, this.height);

  final double width;
  final double height;

  static final Map<String, TerminalCellSize> _cache = {};

  /// 按 [style] 与 [textScaler] 度量单元格（结果按参数缓存：度量要走一遍
  /// 段落排版，不宜每个 build 帧重复）。
  static TerminalCellSize measure(TerminalStyle style, TextScaler textScaler) {
    final key = '${style.fontSize}|${style.height}|${style.fontFamily}'
        '|${textScaler.scale(style.fontSize)}';
    return _cache.putIfAbsent(key, () {
      const test = 'mmmmmmmmmm';
      final textStyle = style.toTextStyle();
      final builder = ParagraphBuilder(textStyle.getParagraphStyle());
      builder.pushStyle(textStyle.getTextStyle(textScaler: textScaler));
      builder.addText(test);
      final paragraph = builder.build();
      paragraph.layout(const ParagraphConstraints(width: double.infinity));
      final cell = TerminalCellSize._(
        paragraph.maxIntrinsicWidth / test.length,
        paragraph.height,
      );
      paragraph.dispose();
      return cell;
    });
  }
}

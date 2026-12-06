import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:xterm/core.dart';
// ignore: implementation_imports — 需要渲染层的精确单元格度量与坐标换算（公开 API 未导出）
import 'package:xterm/src/ui/render.dart';
import 'package:xterm/ui.dart';

import '../../core/models/entities.dart';
import '../../core/settings/app_settings.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import 'host_key_review.dart';
import 'session_registry.dart';
import 'terminal_cell_size.dart';

/// 终端深色主题（深色模式）：墨色画布，ANSI 色取自设计令牌语义色。
const _terminalThemeDark = TerminalTheme(
  cursor: Color(0xFFEDEDED),
  selection: Color(0x4D0070F3), // accent 30%
  foreground: Color(0xFFEDEDED),
  background: Color(0xFF0A0A0A),
  black: Color(0xFF17171A),
  red: Color(0xFFEE0000),
  green: Color(0xFF16A34A),
  yellow: Color(0xFFF5A623),
  blue: Color(0xFF0070F3),
  magenta: Color(0xFFEB367F),
  cyan: Color(0xFF50E3C2),
  white: Color(0xFFEAEAEA),
  brightBlack: Color(0xFF8F8F8F),
  brightRed: Color(0xFFFF6B6B),
  brightGreen: Color(0xFF4ADE80),
  brightYellow: Color(0xFFFFC66D),
  brightBlue: Color(0xFF3291FF),
  brightMagenta: Color(0xFFFF66B8),
  brightCyan: Color(0xFF8CFFE8),
  brightWhite: Color(0xFFFFFFFF),
  searchHitBackground: Color(0x29F5A623),
  searchHitBackgroundCurrent: Color(0x66F5A623),
  searchHitForeground: Color(0xFF0A0A0A),
);

/// 终端浅色主题（浅色模式）：画布与 chrome 同源（#F8F8F9）保证无缝衔接；
/// 前景与黄/青等亮色换用令牌深档（yellowDeep/accentHi 等）保证浅底可读，
/// white 系按惯例保留浅色（多用于反色/底色场景）。
const _terminalThemeLight = TerminalTheme(
  cursor: Color(0xFF0A0A0A),
  selection: Color(0x4D0070F3), // accent 30%
  foreground: Color(0xFF171717),
  background: Color(0xFFF8F8F9), // chrome
  black: Color(0xFF17171A),
  red: Color(0xFFC50000), // redDeep
  green: Color(0xFF16A34A),
  yellow: Color(0xFFAB570A), // yellowDeep
  blue: Color(0xFF0070F3), // accent
  magenta: Color(0xFFEB367F),
  cyan: Color(0xFF0E7490),
  white: Color(0xFFEAEAEA),
  brightBlack: Color(0xFF8F8F8F),
  brightRed: Color(0xFFEE0000),
  brightGreen: Color(0xFF16A34A),
  brightYellow: Color(0xFFAB570A),
  brightBlue: Color(0xFF0761D1), // accentHi
  brightMagenta: Color(0xFFEB367F),
  brightCyan: Color(0xFF0891B2),
  brightWhite: Color(0xFFFFFFFF),
  searchHitBackground: Color(0x29F5A623),
  searchHitBackgroundCurrent: Color(0x66F5A623),
  searchHitForeground: Color(0xFF0A0A0A),
);

/// 按应用明暗取对应终端主题。
TerminalTheme _terminalThemeOf(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? _terminalThemeDark
        : _terminalThemeLight;

/// SSH 终端页：渲染注册表中本服务器的会话；连接与终端缓冲归
/// [SessionRegistry] 所有，页面进出不销毁会话（可从「会话」页返回）。
class TerminalPage extends ConsumerStatefulWidget {
  final String profileId;
  final bool embedded;

  const TerminalPage({
    super.key,
    required this.profileId,
    this.embedded = false,
  });

  @override
  ConsumerState<TerminalPage> createState() => _TerminalPageState();
}

class _TerminalPageState extends ConsumerState<TerminalPage> {
  static const double _handleHitSize = 36;

  /// 终端字体样式：单元格度量（TerminalCellSize.measure）与视图共用同一
  /// 份，保证页面估算的行列与 xterm 内部 resize 完全一致。
  /// 字号来自设置页（appSettingsProvider），变更后本 getter 在 build 中重新
  /// 求值，度量与视图同步换新、当前会话无需重连。
  TerminalStyle get _terminalStyle => TerminalStyle(
        fontSize: ref.watch(appSettingsProvider).terminalFontSize,
        fontFamily: EizhuTokens.mono,
      );

  // TEMP-DEBUG: --dart-define=EIZHU_DEBUG_SELECT=true 时，长按空白改为全选，
  // 便于 adb 合成手势驱动选区测试。
  static const bool _kDebugSelectAll =
      bool.fromEnvironment('EIZHU_DEBUG_SELECT');

  int _cols = 80;
  int _rows = 24;

  /// 选区控制器：监听选区变化以显示复制工具条。
  final TerminalController _terminalController = TerminalController();

  /// 键盘控制：focusNode 常态不可请求焦点（拦下 xterm 在每次按下时的
  /// requestKeyboard，长按才不会弹键盘），点按抬起时手动放开并请求。
  late final FocusNode _focusNode;
  final ScrollController _scrollController = ScrollController();

  /// 最近一次单指按下位置（工具条/气泡锚点）与空区长按观察状态。
  Offset? _pressOrigin;
  bool _pressMoved = false;
  bool _hadSelectionAtDown = false;
  bool _longPressFired = false;
  DateTime _downAt = DateTime.now();
  int _activePointers = 0;
  Timer? _longPressWatch;
  bool _showCopyBar = false;
  bool _showPasteBubble = false;

  /// 选区拖拽手柄拖动中：固定不动的一端与拖动方向。
  CellOffset? _dragAnchorCell;
  bool _draggingStartHandle = false;

  /// 选区正文拖拽扩展中（隐藏复制工具条，结束再显示）。
  bool _extendingSelection = false;

  /// 正文扩展拖拽的基准点（RenderTerminal 局部坐标）。
  Offset? _regionPressLocal;

  /// 手柄拖拽握点补偿：按下时指针相对手柄尖端的偏移
  /// （液滴悬在选区行下方，直接用指针位置会映射到下方行）。
  Offset _handleGrabOffset = Offset.zero;

  final GlobalKey _terminalAreaKey = GlobalKey();

  /// 在终端区渲染树中查找 xterm 的 [RenderTerminal]（唯一实例）。
  RenderTerminal? _findRenderTerminal() {
    final root = _terminalAreaKey.currentContext?.findRenderObject();
    if (root == null) return null;
    RenderTerminal? found;
    void visit(RenderObject ro) {
      if (found != null) return;
      if (ro is RenderTerminal) {
        found = ro;
        return;
      }
      ro.visitChildren(visit);
    }

    visit(root);
    return found;
  }

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(canRequestFocus: false);
    _scrollController.addListener(_onScroll);
    _terminalController.addListener(_onSelectionChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
          ref.read(sessionRegistryProvider.notifier).open(widget.profileId));
    });
  }

  @override
  void dispose() {
    _longPressWatch?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _focusNode.dispose();
    _terminalController.removeListener(_onSelectionChanged);
    _terminalController.dispose();
    super.dispose();
  }

  /// 选区变化 → 显示/隐藏复制工具条与手柄（锚点取长按起始位置）。
  /// 出现选区时收起键盘（Termius 式：选择文本即退出输入态）。
  void _onSelectionChanged() {
    if (!mounted) return;
    final hasSelection = _terminalController.selection != null;
    setState(() {
      if (hasSelection) {
        _longPressWatch?.cancel();
        _showPasteBubble = false;
        _showCopyBar = _pressOrigin != null &&
            _dragAnchorCell == null &&
            !_extendingSelection;
        _closeKeyboard();
      } else {
        _showCopyBar = false;
      }
    });
  }

  void _onScroll() {
    if (mounted) setState(() {});
  }

  /// 键盘开关（见 _focusNode 注释）。
  void _openKeyboard() {
    _focusNode.canRequestFocus = true;
    _focusNode.requestFocus();
  }

  void _closeKeyboard() {
    if (_focusNode.hasFocus) _focusNode.unfocus();
    _focusNode.canRequestFocus = false;
  }

  /// xterm 内部吃掉长按手势且空白处不建选区，从其 API 无法感知「长按空白」：
  /// 用原始指针事件自行观察（600ms > xterm 500ms 阈值），到点时无选区
  /// 即视为长按空白 → 弹出粘贴气泡。
  void _onPointerDown(PointerDownEvent event) {
    _activePointers++;
    _hadSelectionAtDown = _terminalController.selection != null;
    _longPressFired = false;
    _downAt = DateTime.now();
    if (_activePointers > 1) {
      _longPressWatch?.cancel();
      return;
    }
    _pressOrigin = event.localPosition;
    _pressMoved = false;
    _longPressWatch?.cancel();
    _longPressWatch = Timer(const Duration(milliseconds: 600), () {
      _longPressFired = true;
      if (!mounted || _pressMoved || _activePointers > 1) return;
      if (_terminalController.selection != null) return; // 长按在文本上，已有选区
      if (_pressOrigin == null) return;
      _closeKeyboard();
      HapticFeedback.lightImpact();
      if (_kDebugSelectAll) {
        final t = ref
            .read(sessionRegistryProvider.notifier)
            .get(widget.profileId)
            ?.terminal;
        if (t != null) _selectAll(t);
        return;
      }
      setState(() => _showPasteBubble = true);
    });
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (_pressOrigin != null &&
        (event.localPosition - _pressOrigin!).distance > 24) {
      _pressMoved = true;
    }
  }

  void _onPointerUp(PointerEvent event) {
    if (_activePointers > 0) _activePointers--;
    _longPressWatch?.cancel();
    // 仅「快速点按」弹键盘：长按（已触发/已超时）、拖动、按下时有选区
    // （本次点按只负责清除选区）都不弹。
    final quick =
        DateTime.now().difference(_downAt) < const Duration(milliseconds: 400);
    if (_activePointers == 0 &&
        quick &&
        !_pressMoved &&
        !_longPressFired &&
        !_hadSelectionAtDown &&
        _terminalController.selection == null) {
      _openKeyboard();
    }
  }

  void _reconnect() {
    _terminalController.clearSelection();
    ref.read(sessionRegistryProvider.notifier).reconnect(widget.profileId);
  }

  /// xterm 自动 resize 回调由视图布局计算后手动触发。
  void _handleResize(int cols, int rows) {
    if (cols == _cols && rows == _rows) return;
    _cols = cols;
    _rows = rows;
    ref
        .read(sessionRegistryProvider.notifier)
        .get(widget.profileId)
        ?.session
        .resize(cols, rows);
  }

  /// 拖拽手柄按下：记录固定端与握点补偿，隐藏菜单。
  void _onHandlePanStart(DragStartDetails details, bool isStart, Terminal terminal) {
    final range = _terminalController.selection;
    if (range == null) return;
    final rt = _findRenderTerminal();
    if (rt == null) return;
    _draggingStartHandle = isStart;
    _dragAnchorCell = isStart ? range.end : range.begin;
    // 握点参考取边界单元格中心：尖端落在行/列边界线上，getCellOffset
    // 对恰在边界上的点按 floor 归入下一行/列，直接用尖端会整体偏移一格。
    final boundary = isStart ? range.begin : range.end;
    final cellSize = rt.cellSize;
    final tipGlobal =
        rt.localToGlobal(rt.getOffset(CellOffset(boundary.x, boundary.y + 1)));
    final grabRef = tipGlobal +
        Offset(cellSize.width / 2, -cellSize.height / 2);
    _handleGrabOffset = details.globalPosition - grabRef;
    HapticFeedback.selectionClick();
    if (mounted) setState(() => _showCopyBar = false);
  }

  /// 拖拽手柄移动：指针位置经握点补偿 + 渲染层换算回缓冲单元格（含滚动），
  /// 实时改写选区。
  void _onHandlePanUpdate(DragUpdateDetails details, Terminal terminal) {
    final anchor = _dragAnchorCell;
    if (anchor == null || !mounted) return;
    final rt = _findRenderTerminal();
    if (rt == null) return;
    final cell = rt.getCellOffset(
        rt.globalToLocal(details.globalPosition - _handleGrabOffset));
    final buffer = terminal.buffer;
    final clamped = CellOffset(
      cell.x.clamp(0, buffer.viewWidth - 1),
      cell.y.clamp(0, buffer.height - 1),
    );
    _terminalController.setSelection(
      buffer.createAnchorFromOffset(_draggingStartHandle ? clamped : anchor),
      buffer.createAnchorFromOffset(_draggingStartHandle ? anchor : clamped),
    );
  }

  void _onHandlePanEnd() {
    _dragAnchorCell = null;
    if (mounted && _terminalController.selection != null) {
      setState(() => _showCopyBar = true);
    }
  }

  /// 选区正文手势起点（长按与直接拖动共用）：记录基准点、重选按点所在词。
  void _onRegionDragStart(Offset global) {
    final rt = _findRenderTerminal();
    if (rt == null) return;
    _regionPressLocal = rt.globalToLocal(global);
    _extendingSelection = true;
    HapticFeedback.selectionClick();
    rt.selectWord(_regionPressLocal!);
    if (mounted) setState(() => _showCopyBar = false);
  }

  /// 逐词扩展（长按拖动，与 xterm 原生长按拖动语义一致）。
  void _onRegionWordDragUpdate(Offset global) {
    final rt = _findRenderTerminal();
    final press = _regionPressLocal;
    if (rt == null || press == null) return;
    rt.selectWord(press, rt.globalToLocal(global));
  }

  /// 逐字符扩展（触摸直接拖动，与 xterm 触摸拖动语义一致）。
  void _onRegionCharDragUpdate(Offset global) {
    final rt = _findRenderTerminal();
    final press = _regionPressLocal;
    if (rt == null || press == null) return;
    rt.selectCharacters(press, rt.globalToLocal(global));
  }

  void _onRegionDragEnd() {
    _regionPressLocal = null;
    _extendingSelection = false;
    if (mounted && _terminalController.selection != null) {
      setState(() => _showCopyBar = true);
    }
  }

  /// 轻点选区正文：清除选区（复制工具条随选区消失）。
  void _onRegionTapped() {
    _terminalController.clearSelection();
  }

  /// 选区正文覆盖层：每个选区行一段（首/末行按 begin/end 裁剪列）。
  /// xterm 的触摸路径无法扩展选区（Pan 仅注册给鼠标），且其点按回调在
  /// 按住 100ms 后会清掉选区——覆盖层 opaque 吸收选区矩形的命中，
  /// 按住/拖动选区正文由此层接管，不再触发 xterm 的清选区。
  List<Widget> _selectionOverlays(Terminal terminal) {
    final rt = _findRenderTerminal();
    final rootBox = _terminalAreaKey.currentContext?.findRenderObject();
    final range = _terminalController.selection;
    if (rt == null || rootBox is! RenderBox || range == null) {
      return const [];
    }
    final span = range.normalized;
    final viewWidth = terminal.buffer.viewWidth;
    final overlays = <Widget>[];
    for (var y = span.begin.y; y <= span.end.y; y++) {
      final x0 = y == span.begin.y ? span.begin.x : 0;
      final x1 = y == span.end.y ? span.end.x : viewWidth;
      final topLeft = rootBox
          .globalToLocal(rt.localToGlobal(rt.getOffset(CellOffset(x0, y))));
      final bottomRight = rootBox
          .globalToLocal(rt.localToGlobal(rt.getOffset(CellOffset(x1, y + 1))));
      overlays.add(Positioned(
        // Key 稳定行段与手柄的元素匹配：选区行数变化时 Stack 按位置
        // 对齐子树会错配，拖拽中的手势识别器元素被销毁导致拖动中断。
        key: ValueKey('sel-overlay-$y'),
        left: topLeft.dx,
        top: topLeft.dy,
        width: bottomRight.dx - topLeft.dx,
        height: bottomRight.dy - topLeft.dy,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (_) => _onRegionTapped(),
          onLongPressStart: (d) => _onRegionDragStart(d.globalPosition),
          onLongPressMoveUpdate: (d) => _onRegionWordDragUpdate(d.globalPosition),
          onLongPressEnd: (_) => _onRegionDragEnd(),
          onPanStart: (d) => _onRegionDragStart(d.globalPosition),
          onPanUpdate: (d) => _onRegionCharDragUpdate(d.globalPosition),
          onPanEnd: (_) => _onRegionDragEnd(),
          child: const SizedBox.expand(),
        ),
      ));
    }
    return overlays;
  }

  /// 复制选区文本到剪贴板（选区为空则仅收起工具条）。
  Future<void> _copySelection(Terminal terminal) async {
    final range = _terminalController.selection;
    if (range != null) {
      final text = terminal.buffer.getText(range);
      if (text.trim().isNotEmpty) {
        await Clipboard.setData(ClipboardData(text: text));
        HapticFeedback.lightImpact();
      }
    }
    _terminalController.clearSelection();
  }

  /// 全选（可见缓冲含滚动回看区）。
  void _selectAll(Terminal terminal) {
    final buffer = terminal.buffer;
    _terminalController.setSelection(
      buffer.createAnchorFromOffset(const CellOffset(0, 0)),
      buffer.createAnchorFromOffset(
          CellOffset(buffer.viewWidth - 1, buffer.height - 1)),
    );
  }

  /// 粘贴剪贴板到 PTY（经 bracketed paste，会话断开时为 no-op）。
  Future<void> _pasteClipboard(Terminal terminal) async {
    if (mounted) setState(() => _showPasteBubble = false);
    final data = await Clipboard.getData('text/plain');
    final text = data?.text;
    if (text != null && text.isNotEmpty) {
      terminal.paste(text);
      HapticFeedback.lightImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final terminalTheme = _terminalThemeOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profiles =
        ref.watch(profilesProvider).asData?.value ?? const <ProfileEntity>[];
    final profile = profiles.where((x) => x.id == widget.profileId).firstOrNull;
    final active = ref
        .watch(sessionRegistryProvider)
        .where((e) => e.profileId == widget.profileId)
        .firstOrNull;
    final connecting = profile != null &&
        (active == null || active.status == SshSessionStatus.connecting);
    final failed = active?.status == SshSessionStatus.failed;
    final connected = active?.status == SshSessionStatus.connected;
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;

    // 沉浸式：状态栏/导航栏与 AppBar 融入终端画布，随应用明暗切换。
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark
          ? const SystemUiOverlayStyle(
              statusBarColor: Color(0x00000000),
              statusBarIconBrightness: Brightness.light,
              statusBarBrightness: Brightness.dark,
              systemNavigationBarColor: Color(0xFF0A0A0A),
              systemNavigationBarIconBrightness: Brightness.light,
            )
          : const SystemUiOverlayStyle(
              statusBarColor: Color(0x00000000),
              statusBarIconBrightness: Brightness.dark,
              statusBarBrightness: Brightness.light,
              systemNavigationBarColor: Color(0xFFF8F8F9),
              systemNavigationBarIconBrightness: Brightness.dark,
            ),
      child: Scaffold(
        backgroundColor: terminalTheme.background,
        appBar: widget.embedded
            ? null
            : AppBar(
                backgroundColor: terminalTheme.background,
                title: _AppBarTitle(profile: profile),
                actions: [
                  if (profile != null)
                    IconButton(
                      tooltip: '浏览文件',
                      icon: const Icon(LucideIcons.folder),
                      onPressed: () => context.push(
                        '/files/${Uri.encodeComponent(widget.profileId)}',
                      ),
                    ),
                  IconButton(
                    icon: const Icon(LucideIcons.rotateCcw, size: 17),
                    tooltip: '重新连接',
                    onPressed: connecting ? null : _reconnect,
                  ),
                ],
              ),
        body: _buildBody(context, profile, active, connecting, failed),
        bottomNavigationBar: connected
            ? _TerminalToolbar(
                onSend: active!.session.write,
                keyboardVisible: keyboardVisible,
                onKeyboard: keyboardVisible ? _closeKeyboard : _openKeyboard,
              )
            : null,
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ProfileEntity? profile,
    ActiveSession? active,
    bool connecting,
    bool failed,
  ) {
    final p = EizhuPalette.of(context);
    final terminalTheme = _terminalThemeOf(context);
    if (profile == null) {
      return _errorBody(context, '找不到服务器条目');
    }
    if (connecting) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: EizhuTokens.spaceSm),
            Text('正在连接…', style: TextStyle(fontSize: 13.5, color: p.fg3)),
            if (active?.stage != null) ...[
              const SizedBox(height: EizhuTokens.spaceXxs),
              Text(active!.stage!,
                  style: EizhuTheme.mono(context, size: 11.5, color: p.fg4)),
            ],
          ],
        ),
      );
    }
    if (failed) {
      final issue = active?.hostKeyIssue;
      if (issue != null) {
        return HostKeyReview(
          issue: issue,
          onTrust: () => ref
              .read(sessionRegistryProvider.notifier)
              .trustHostKey(widget.profileId),
        );
      }
      return _errorBody(context, active?.error ?? '连接失败');
    }
    // connected / closed：缓冲保留（远端断开时终端内有 [会话已结束] 提示，
    // 可经 AppBar「重新连接」重拨）。
    return LayoutBuilder(
      builder: (context, constraints) {
        // 行列估算用与 xterm 内部一致的精确度量（字体已在 main() 预载，
        // 首帧即真值，不再依赖手填常数）。
        final cell = TerminalCellSize.measure(
            _terminalStyle, MediaQuery.textScalerOf(context));
        final cols =
            (constraints.maxWidth / cell.width).floor().clamp(40, 300);
        final rows =
            (constraints.maxHeight / cell.height).floor().clamp(10, 200);
        // 视口高度取整为行高整数倍：xterm 的 stick-to-bottom 按
        // 「行数×行高 − 视口高」做像素级钉底，非整行高度会让钉底位置
        // 带残差、首行被裁掉一截；把 < 一行高的残差挪到容器底部由背景
        // 色吸收，maxScrollExtent 即恒为整行倍数（对齐 xterm.js 的整数
        // 行滚动几何）。
        final leftover =
            math.max(constraints.maxHeight - rows * cell.height, 0.0);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _handleResize(cols, rows);
        });
        final terminal = active!.terminal;
        final selection = _terminalController.selection;
        // 复制工具条按选区包围盒定位（悬在选区上方/手柄下方），不遮挡选中内容。
        final copyBarPlacement =
            _showCopyBar && _pressOrigin != null
                ? _copyBarPlacement(terminal, constraints.biggest)
                : null;
        return Listener(
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerUp,
          onPointerCancel: _onPointerUp,
          child: Stack(
            key: _terminalAreaKey,
            children: [
              Positioned.fill(
                child: Container(
                  color: terminalTheme.background,
                  padding: EdgeInsets.only(bottom: leftover),
                  child: TerminalView(
                    terminal,
                    key: ObjectKey(terminal),
                    controller: _terminalController,
                    focusNode: _focusNode,
                    scrollController: _scrollController,
                    // 默认不弹键盘：点按抬起时由 _onPointerUp 打开。
                    hardwareKeyboardOnly: false,
                    textStyle: _terminalStyle,
                    theme: terminalTheme,
                  ),
                ),
              ),
              if (selection != null) ...[
                ..._selectionOverlays(terminal),
                _selectionHandle(
                  terminal,
                  cell: selection.begin,
                  isStart: true,
                ),
                _selectionHandle(
                  terminal,
                  cell: selection.end,
                  isStart: false,
                ),
              ],
              if (copyBarPlacement != null)
                _anchorMenu(
                  context,
                  anchor: copyBarPlacement.$1,
                  top: copyBarPlacement.$2,
                  maxWidth: constraints.maxWidth,
                  items: [
                    ('复制', () => _copySelection(terminal)),
                    ('全选', () => _selectAll(terminal)),
                  ],
                ),
              if (_showPasteBubble && _pressOrigin != null)
                _anchorMenu(
                  context,
                  anchor: _pressOrigin!,
                  maxWidth: constraints.maxWidth,
                  items: [
                    ('粘贴', () => _pasteClipboard(terminal)),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  /// 选区拖拽手柄：液滴样式悬在选区行下方（Termius 式），可拖动改写选区。
  /// begin/end 均为选区边界（end 为排他边界，指向末单元格右侧），
  /// 经渲染层 getOffset 换算（真实单元格度量 + 滚动/内边距补偿），
  /// 手柄尖端精确落在边界列上。命中区 36px：behavior 必须为 opaque——
  /// CustomPaint 无 child 时默认不参与命中，否则手柄对触摸透明、
  /// 拖动会被终端手势抢走。
  Widget _selectionHandle(
    Terminal terminal, {
    required CellOffset cell,
    required bool isStart,
  }) {
    final rt = _findRenderTerminal();
    final rootBox = _terminalAreaKey.currentContext?.findRenderObject();
    if (rt == null || rootBox is! RenderBox) return const SizedBox.shrink();
    // 选区行底部在渲染坐标系中的位置（含滚动补偿，跟随回看区滚动）。
    final pos = rootBox
        .globalToLocal(rt.localToGlobal(rt.getOffset(CellOffset(cell.x, cell.y + 1))));
    return Positioned(
      key: ValueKey(isStart ? 'sel-handle-start' : 'sel-handle-end'),
      left: pos.dx - _handleHitSize / 2,
      top: pos.dy + 2,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (d) => _onHandlePanStart(d, isStart, terminal),
        onPanUpdate: (d) => _onHandlePanUpdate(d, terminal),
        onPanEnd: (_) => _onHandlePanEnd(),
        child: SizedBox(
          width: _handleHitSize,
          height: _handleHitSize,
          child: const CustomPaint(painter: _DropletPainter()),
        ),
      ),
    );
  }

  /// 选区可视包围盒（Stack 坐标，含滚动补偿）：复制工具条定位用。
  Rect? _selectionRect(Terminal terminal) {
    final rt = _findRenderTerminal();
    final rootBox = _terminalAreaKey.currentContext?.findRenderObject();
    final range = _terminalController.selection;
    if (rt == null || rootBox is! RenderBox || range == null) return null;
    final span = range.normalized;
    final topLeft = rootBox.globalToLocal(
        rt.localToGlobal(rt.getOffset(CellOffset(span.begin.x, span.begin.y))));
    final bottomRight = rootBox.globalToLocal(rt.localToGlobal(
        rt.getOffset(CellOffset(span.end.x, span.end.y + 1))));
    return Rect.fromPoints(topLeft, bottomRight);
  }

  /// 复制工具条位置：水平取选区包围盒中心，垂直优先悬在选区上方
  /// （Termius 式，不遮挡选中内容）；上方放不下且下方有空间则放到液滴
  /// 手柄之下；全选等上下均放不下时贴可视区顶部（允许遮挡，兜底）。
  (Offset, double)? _copyBarPlacement(Terminal terminal, Size viewport) {
    final rect = _selectionRect(terminal);
    if (rect == null) return null;
    const menuHeight = 36.0;
    const gap = 8.0;
    // 液滴手柄悬在选区行下方 2..38px，下方摆放需先让过手柄。
    const handleClearance = 38.0;
    final anchor = Offset(rect.center.dx, rect.top);
    final aboveTop = rect.top - menuHeight - gap;
    if (aboveTop >= 0) return (anchor, aboveTop);
    final belowTop = rect.bottom + handleClearance + gap;
    if (belowTop + menuHeight <= viewport.height) {
      return (anchor, belowTop);
    }
    return (anchor, math.max(0.0, aboveTop));
  }

  /// Termius 式上下文菜单：悬浮胶囊（越界时收敛进可视区）。
  /// [anchor] 为菜单水平中心；[top] 给出时直接作为菜单顶部 y
  /// （复制条按选区定位），缺省锚在按点上方（粘贴气泡）。
  Widget _anchorMenu(
    BuildContext context, {
    required Offset anchor,
    double? top,
    required double maxWidth,
    required List<(String, VoidCallback)> items,
  }) {
    final p = EizhuPalette.of(context);
    const itemWidth = 64.0;
    const itemHeight = 36.0;
    final menuWidth = items.length * itemWidth;
    final left = math.max(
        12.0, math.min(anchor.dx - menuWidth / 2, maxWidth - menuWidth - 12.0));
    final topY = top ?? math.max(8.0, anchor.dy - itemHeight - 12);
    return Positioned(
      left: left,
      top: topY,
      child: TapRegion(
        onTapOutside: (_) {
          // 只收起粘贴气泡。清除选区不在这里做：菜单外的按下若是拖拽
          // 的起点（选区正文/手柄），在此清选区会直接杀掉拖拽；
          // 选区由正文轻点（_onRegionTapped）或终端点按自行清除。
          if (!mounted) return;
          if (_showPasteBubble) {
            setState(() => _showPasteBubble = false);
          }
        },
        child: Material(
          color: p.panel,
          elevation: 4,
          shadowColor: const Color(0x40000000),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EizhuTokens.radiusMd),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Container(width: 1, height: 18, color: p.borderSubtle),
                InkWell(
                  onTap: items[i].$2,
                  child: SizedBox(
                    width: itemWidth,
                    height: itemHeight,
                    child: Center(
                      child: Text(
                        items[i].$1,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: p.fg2),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorBody(BuildContext context, String message) {
    final p = EizhuPalette.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.triangleAlert,
              size: 36, color: EizhuExt.of(context).red),
          const SizedBox(height: EizhuTokens.spaceSm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: EizhuTokens.spaceLg),
            child: Text(message,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, height: 1.5, color: p.fg2)),
          ),
          const SizedBox(height: EizhuTokens.spaceMd),
          EzBusyButton(
            label: '重试',
            expand: false,
            onPressed: _reconnect,
          ),
        ],
      ),
    );
  }
}

/// 选区手柄：圆点 + 上引液滴尾（accent 蓝，深浅主题通用）。
class _DropletPainter extends CustomPainter {
  const _DropletPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const color = Color(0xFF0070F3); // accent
    final paint = Paint()..color = color;
    final cx = size.width / 2;
    const r = 10.0;
    final cy = size.height - r - 1;
    canvas.drawCircle(Offset(cx, cy), r, paint);
    final path = Path()
      ..moveTo(cx - 4, cy - r + 3)
      ..lineTo(cx, 0)
      ..lineTo(cx + 4, cy - r + 3)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// AppBar 标题：服务器名 + user@host（等宽小字）。
class _AppBarTitle extends StatelessWidget {
  final ProfileEntity? profile;

  const _AppBarTitle({required this.profile});

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final profile = this.profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
            profile == null
                ? '终端'
                : (profile.name.isEmpty ? profile.host : profile.name),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w600, color: p.fg)),
        if (profile != null)
          Text('${profile.username}@${profile.host}:${profile.port}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EizhuTheme.mono(context, size: 11.5, color: p.fg3)),
      ],
    );
  }
}

/// 底部键盘入口与可横滑的终端快捷键。
class _TerminalToolbar extends StatelessWidget {
  final ValueChanged<String> onSend;
  final VoidCallback onKeyboard;
  final bool keyboardVisible;

  const _TerminalToolbar({
    required this.onSend,
    required this.onKeyboard,
    required this.keyboardVisible,
  });

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final keys = <(String, String)>[
      ('ESC', '\x1b'),
      ('TAB', '\t'),
      ('^C', '\x03'),
      ('↑', '\x1b[A'),
      ('↓', '\x1b[B'),
      ('←', '\x1b[D'),
      ('→', '\x1b[C'),
      ('^D', '\x04'),
      ('^Z', '\x1a'),
      ('|', '|'),
      ('/', '/'),
      ('-', '-'),
    ];
    return SafeArea(
      top: false,
      child: ColoredBox(
        color: p.panel,
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: IconButton.filledTonal(
                  tooltip: keyboardVisible ? '收起键盘' : '显示键盘',
                  onPressed: onKeyboard,
                  icon: const Icon(Icons.keyboard_outlined, size: 22),
                ),
              ),
              Expanded(
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(0, 6, 10, 6),
                  children: [
                    for (final (label, seq) in keys)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Material(
                          color: p.elevated,
                          borderRadius: BorderRadius.circular(
                            EizhuTokens.radiusMd,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              EizhuTokens.radiusMd,
                            ),
                            onTap: () => onSend(seq),
                            child: Container(
                              constraints: const BoxConstraints(minWidth: 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                label,
                                style: EizhuTheme.mono(
                                  context,
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: p.fg,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

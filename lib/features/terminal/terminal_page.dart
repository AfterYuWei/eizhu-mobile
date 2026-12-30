import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:xterm/core.dart';
// ignore: implementation_imports — 需要渲染层的精确单元格度量与坐标换算（公开 API 未导出）
import 'package:xterm/src/ui/render.dart';
import 'package:xterm/ui.dart';

import '../../core/models/entities.dart';
import '../../core/settings/app_settings.dart';
import '../../core/storage/file_bridge.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../servers/profile_edit_page.dart';
import '../snippets/snippets_view.dart';
import 'host_key_review.dart';
import 'port_forward_sheet.dart';
import 'session_registry.dart';
import 'terminal_cell_size.dart';
import 'terminal_themes.dart';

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

class _TerminalPageState extends ConsumerState<TerminalPage>
    with WidgetsBindingObserver {
  static const double _handleHitSize = 36;
  static const double _horizontalPadding = 8;
  static const double _edgeBuffer = 12;
  static const double _toolbarHeight = 56;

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
  static const bool _kDebugSelectAll = bool.fromEnvironment(
    'EIZHU_DEBUG_SELECT',
  );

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
  bool _searchOpen = false;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  List<({int line, int start, int end})> _searchMatches = const [];
  int _searchCursor = 0;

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
    WidgetsBinding.instance.addObserver(this);
    _focusNode = FocusNode(canRequestFocus: false);
    _scrollController.addListener(_onScroll);
    _terminalController.addListener(_onSelectionChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final mq = MediaQuery.of(context);
      final cell = TerminalCellSize.measure(
        TerminalStyle(
          fontSize: ref.read(appSettingsProvider).terminalFontSize,
          fontFamily: EizhuTokens.mono,
        ),
        mq.textScaler,
      );
      final topInset = widget.embedded ? 0.0 : mq.padding.top + kToolbarHeight;
      final bottomInset = _toolbarHeight + mq.padding.bottom;
      final innerW = math.max(
        mq.size.width - _horizontalPadding * 2,
        cell.width,
      );
      final innerH = math.max(
        mq.size.height - topInset - bottomInset - _edgeBuffer * 2,
        cell.height,
      );
      final initCols = (innerW / cell.width).floor().clamp(40, 300);
      final initRows = (innerH / cell.height).floor().clamp(6, 200);
      final registry = ref.read(sessionRegistryProvider.notifier);
      registry.setPreferredSize(initCols, initRows);
      unawaited(registry.open(widget.profileId));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchFocusNode.dispose();
    _searchController.dispose();
    _longPressWatch?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _focusNode.dispose();
    _terminalController.removeListener(_onSelectionChanged);
    _terminalController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    if (!ref.read(appSettingsProvider).autoReconnect) return;
    final active = ref
        .read(sessionRegistryProvider.notifier)
        .get(widget.profileId);
    if (active?.status == SshSessionStatus.closed) {
      _reconnect();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('已切回前台，正在自动重新连接…')));
    }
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
        _showCopyBar =
            _pressOrigin != null &&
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

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    final maxExtent = _scrollController.position.maxScrollExtent;
    if (_scrollController.offset < maxExtent) {
      _scrollController.jumpTo(maxExtent);
    }
  }

  void _sendToTerminal(ActiveSession active, String data) {
    _scrollToBottom();
    active.session.write(data);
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
    final notifier = ref.read(sessionRegistryProvider.notifier);
    notifier.setPreferredSize(cols, rows);
    notifier.get(widget.profileId)?.session.resize(cols, rows);
  }

  /// 拖拽手柄按下：记录固定端与握点补偿，隐藏菜单。
  void _onHandlePanStart(
    DragStartDetails details,
    bool isStart,
    Terminal terminal,
  ) {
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
    final tipGlobal = rt.localToGlobal(
      rt.getOffset(CellOffset(boundary.x, boundary.y + 1)),
    );
    final grabRef =
        tipGlobal + Offset(cellSize.width / 2, -cellSize.height / 2);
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
      rt.globalToLocal(details.globalPosition - _handleGrabOffset),
    );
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
      final topLeft = rootBox.globalToLocal(
        rt.localToGlobal(rt.getOffset(CellOffset(x0, y))),
      );
      final bottomRight = rootBox.globalToLocal(
        rt.localToGlobal(rt.getOffset(CellOffset(x1, y + 1))),
      );
      overlays.add(
        Positioned(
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
            onLongPressMoveUpdate: (d) =>
                _onRegionWordDragUpdate(d.globalPosition),
            onLongPressEnd: (_) => _onRegionDragEnd(),
            onPanStart: (d) => _onRegionDragStart(d.globalPosition),
            onPanUpdate: (d) => _onRegionCharDragUpdate(d.globalPosition),
            onPanEnd: (_) => _onRegionDragEnd(),
            child: const SizedBox.expand(),
          ),
        ),
      );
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
        CellOffset(buffer.viewWidth - 1, buffer.height - 1),
      ),
    );
  }

  /// 粘贴剪贴板到 PTY（经 bracketed paste，会话断开时为 no-op）。
  Future<void> _pasteClipboard(Terminal terminal) async {
    if (mounted) setState(() => _showPasteBubble = false);
    final data = await Clipboard.getData('text/plain');
    final text = data?.text;
    if (text != null && text.isNotEmpty) {
      _scrollToBottom();
      terminal.paste(text);
      HapticFeedback.lightImpact();
    }
  }

  /// 提取完整终端滚动缓冲文本（去除每行尾随空格与末尾空行）。
  String _dumpScrollback(Terminal terminal) {
    final buffer = terminal.buffer;
    final lines = <String>[];
    for (var y = 0; y < buffer.height; y++) {
      lines.add(buffer.lines[y].getText().trimRight());
    }
    while (lines.isNotEmpty && lines.last.isEmpty) {
      lines.removeLast();
    }
    return '${lines.join('\n')}\n';
  }

  Future<void> _exportLog(Terminal terminal, ProfileEntity? profile) async {
    final content = _dumpScrollback(terminal);
    if (content.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('当前会话暂无输出可导出')));
      return;
    }
    final rawName =
        (profile?.name.isNotEmpty == true
                ? profile!.name
                : profile?.host ?? 'session')
            .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final stamp = DateFormat('yyyyMMdd-HHmmss').format(DateTime.now());
    try {
      final saved = await NativeFileBridge.exportText(
        filename: '$rawName-$stamp.log',
        content: content,
      );
      if (mounted && saved != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('会话日志已保存至 $saved')));
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: content));
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('导出对话框不可用，已复制日志到剪贴板')));
      }
    }
  }

  void _runSearch(Terminal terminal, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      setState(() {
        _searchMatches = const [];
        _searchCursor = 0;
      });
      _terminalController.clearSelection();
      return;
    }
    final buffer = terminal.buffer;
    final matches = <({int line, int start, int end})>[];
    for (var y = 0; y < buffer.height; y++) {
      final text = buffer.lines[y].getText();
      final lower = text.toLowerCase();
      var from = 0;
      while (true) {
        final idx = lower.indexOf(q, from);
        if (idx < 0) break;
        matches.add((line: y, start: idx, end: idx + q.length));
        from = idx + math.max(1, q.length);
      }
    }
    setState(() {
      _searchMatches = matches;
      _searchCursor = matches.isEmpty ? 0 : matches.length - 1;
    });
    if (matches.isNotEmpty) {
      _jumpToMatch(terminal, _searchCursor);
    } else {
      _terminalController.clearSelection();
    }
  }

  void _jumpToMatch(Terminal terminal, int index) {
    if (_searchMatches.isEmpty) return;
    final safeIdx = index % _searchMatches.length;
    final hit =
        _searchMatches[safeIdx < 0 ? safeIdx + _searchMatches.length : safeIdx];
    final buffer = terminal.buffer;
    _terminalController.setSelection(
      buffer.createAnchorFromOffset(CellOffset(hit.start, hit.line)),
      buffer.createAnchorFromOffset(
        CellOffset(math.min(hit.end, buffer.viewWidth), hit.line),
      ),
    );
    setState(() {
      _searchCursor = safeIdx < 0 ? safeIdx + _searchMatches.length : safeIdx;
      _showCopyBar = false;
    });
    final rt = _findRenderTerminal();
    if (rt != null && _scrollController.hasClients) {
      final targetOffset = (hit.line * rt.cellSize.height - 80).clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      );
      unawaited(
        _scrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  /// 在终端内打开命令片段快捷选择器：点击立即发送执行，或点插入按钮仅写入不回车。
  void _openSnippetsSheet(BuildContext themedContext, ActiveSession active) {
    _closeKeyboard();
    ezShowSheet<void>(
      context: themedContext,
      title: '命令片段',
      titleAction: IconButton(
        tooltip: '新片段',
        icon: const Icon(LucideIcons.plus, size: 18),
        onPressed: () => showSnippetEditSheet(themedContext),
      ),
      builder: (_) => _TerminalSnippetsSheet(
        onSend: (cmd, {required bool execute}) {
          final payload = execute && !cmd.endsWith('\n') ? '$cmd\n' : cmd;
          _sendToTerminal(active, payload);
          HapticFeedback.lightImpact();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final resolvedTheme = resolveTerminalTheme(
      context,
      scheme: settings.terminalScheme,
      preference: settings.terminalTheme,
    );
    final terminalTheme = resolvedTheme.theme;
    final isDark = resolvedTheme.isDark;
    final profiles =
        ref.watch(profilesProvider).asData?.value ?? const <ProfileEntity>[];
    final groups =
        ref.watch(groupsProvider).asData?.value ?? const <GroupEntity>[];
    final active = ref
        .watch(sessionRegistryProvider)
        .where((e) => e.profileId == widget.profileId)
        .firstOrNull;
    final profile =
        profiles.where((x) => x.id == widget.profileId).firstOrNull ??
        active?.ephemeralProfile ??
        ref
            .read(sessionRegistryProvider.notifier)
            .resolveProfile(widget.profileId);
    final connecting =
        profile != null &&
        (active == null || active.status == SshSessionStatus.connecting);
    final failed = active?.status == SshSessionStatus.failed;
    final connected = active?.status == SshSessionStatus.connected;
    final closed = active?.status == SshSessionStatus.closed;
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    final barFg = isDark ? EizhuPalette.dark.fg : EizhuPalette.light.fg;
    final barFg3 = isDark ? EizhuPalette.dark.fg3 : EizhuPalette.light.fg3;

    final overlayStyle = isDark
        ? SystemUiOverlayStyle(
            statusBarColor: const Color(0x00000000),
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemNavigationBarColor: terminalTheme.background,
            systemNavigationBarIconBrightness: Brightness.light,
          )
        : SystemUiOverlayStyle(
            statusBarColor: const Color(0x00000000),
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
            systemNavigationBarColor: terminalTheme.background,
            systemNavigationBarIconBrightness: Brightness.dark,
          );

    final topInset = widget.embedded
        ? 0.0
        : MediaQuery.paddingOf(context).top + kToolbarHeight;
    final bottomSafe = keyboardVisible
        ? 0.0
        : MediaQuery.paddingOf(context).bottom;
    final bottomBarHeight = (connected || closed)
        ? _toolbarHeight + bottomSafe
        : 0.0;

    // 沉浸式：当终端独立设为深色/浅色或使用配色方案时，整页子树统一切换对应明暗主题，
    // 避免浅色应用 + 深色终端画布下文字与状态栏对比度不足。
    return Theme(
      data: isDark ? EizhuTheme.dark() : EizhuTheme.light(),
      child: Builder(
        builder: (context) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: Scaffold(
            backgroundColor: terminalTheme.background,
            extendBodyBehindAppBar: !widget.embedded,
            resizeToAvoidBottomInset: true,
            appBar: widget.embedded
                ? null
                : AppBar(
                    backgroundColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    elevation: 0,
                    scrolledUnderElevation: 0,
                    systemOverlayStyle: overlayStyle,
                    foregroundColor: barFg,
                    iconTheme: IconThemeData(color: barFg3, size: 18),
                    title: _AppBarTitle(
                      profile: profile,
                      fg: barFg,
                      fg3: barFg3,
                    ),
                    actions: [
                      if (connected && active != null)
                        IconButton(
                          tooltip: '搜索输出',
                          icon: Icon(
                            LucideIcons.search,
                            size: 18,
                            color: _searchOpen
                                ? EizhuPalette.of(context).accent
                                : barFg3,
                          ),
                          onPressed: () {
                            final opening = !_searchOpen;
                            if (opening) {
                              _closeKeyboard();
                            } else {
                              _searchFocusNode.unfocus();
                            }
                            setState(() {
                              _searchOpen = opening;
                              if (!_searchOpen) {
                                _searchController.clear();
                                _searchMatches = const [];
                                _terminalController.clearSelection();
                              }
                            });
                            if (opening) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted && _searchOpen) {
                                  _searchFocusNode.requestFocus();
                                }
                              });
                            }
                          },
                        ),
                      if (profile != null)
                        IconButton(
                          tooltip: '浏览文件',
                          icon: const Icon(LucideIcons.folder),
                          onPressed: () => context.push(
                            '/files/${Uri.encodeComponent(widget.profileId)}',
                          ),
                        ),
                      PopupMenuButton<String>(
                        tooltip: '更多终端操作',
                        icon: Icon(
                          LucideIcons.ellipsis,
                          size: 19,
                          color: barFg3,
                        ),
                        onSelected: (action) async {
                          if (action == 'reconnect') {
                            _reconnect();
                          } else if (action == 'forwards' && active != null) {
                            _closeKeyboard();
                            await showPortForwardSheet(
                              context,
                              session: active,
                            );
                          } else if (action == 'export' && active != null) {
                            await _exportLog(active.terminal, profile);
                          } else if (action == 'copy_all' && active != null) {
                            final text = _dumpScrollback(active.terminal);
                            await Clipboard.setData(ClipboardData(text: text));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('已复制会话输出')),
                              );
                            }
                          }
                        },
                        itemBuilder: (_) => [
                          if (connected && active != null)
                            const PopupMenuItem(
                              value: 'forwards',
                              child: Text('端口转发 (-L / -R)'),
                            ),
                          if (active != null && !connecting && !failed) ...[
                            const PopupMenuItem(
                              value: 'export',
                              child: Text('导出会话日志'),
                            ),
                            const PopupMenuItem(
                              value: 'copy_all',
                              child: Text('复制全部输出'),
                            ),
                          ],
                          PopupMenuItem(
                            value: 'reconnect',
                            enabled: !connecting,
                            child: const Text('重新连接'),
                          ),
                        ],
                      ),
                    ],
                  ),
            body: Stack(
              children: [
                Positioned.fill(
                  child: _buildBody(
                    context,
                    profile,
                    groups,
                    active,
                    connecting,
                    failed,
                    terminalTheme,
                    topInset: topInset,
                    bottomBarHeight: bottomBarHeight,
                  ),
                ),
                if (connected)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _TerminalToolbar(
                      backgroundColor: terminalTheme.background,
                      isDark: isDark,
                      onSend: (seq) => _sendToTerminal(active!, seq),
                      keyboardVisible: keyboardVisible,
                      onKeyboard: keyboardVisible
                          ? _closeKeyboard
                          : _openKeyboard,
                      onSnippets: () => _openSnippetsSheet(context, active!),
                      onPaste: () => _pasteClipboard(active!.terminal),
                    ),
                  )
                else if (closed)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _DisconnectedBar(
                      backgroundColor: terminalTheme.background,
                      keyboardVisible: keyboardVisible,
                      onReconnect: _reconnect,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ProfileEntity? profile,
    List<GroupEntity> groups,
    ActiveSession? active,
    bool connecting,
    bool failed,
    TerminalTheme terminalTheme, {
    required double topInset,
    required double bottomBarHeight,
  }) {
    final p = EizhuPalette.of(context);
    if (profile == null) {
      return Padding(
        padding: EdgeInsets.only(top: topInset),
        child: _errorBody(context, '找不到服务器条目'),
      );
    }
    if (connecting) {
      return Padding(
        padding: EdgeInsets.only(top: topInset),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: EizhuTokens.spaceSm),
              Text('正在连接…', style: TextStyle(fontSize: 13.5, color: p.fg3)),
              if (active?.stage != null) ...[
                const SizedBox(height: EizhuTokens.spaceXxs),
                Text(
                  active!.stage!,
                  style: EizhuTheme.mono(context, size: 11.5, color: p.fg4),
                ),
              ],
            ],
          ),
        ),
      );
    }
    if (failed) {
      final issue = active?.hostKeyIssue;
      if (issue != null) {
        return Padding(
          padding: EdgeInsets.only(top: topInset),
          child: HostKeyReview(
            issue: issue,
            onTrust: () => ref
                .read(sessionRegistryProvider.notifier)
                .trustHostKey(widget.profileId),
          ),
        );
      }
      return Padding(
        padding: EdgeInsets.only(top: topInset),
        child: _errorBody(
          context,
          active?.error ?? '连接失败',
          profile: profile,
          groups: groups,
        ),
      );
    }
    // connected / closed：缓冲保留（远端断开时终端内有 [会话已结束] 提示，
    // 可经 AppBar「重新连接」重拨）。
    return LayoutBuilder(
      builder: (context, constraints) {
        // 行列估算用与 xterm 内部一致的精确度量（字体已在 main() 预载，
        // 首帧即真值，不再依赖手填常数）。
        final cell = TerminalCellSize.measure(
          _terminalStyle,
          MediaQuery.textScalerOf(context),
        );
        final topContentPad = topInset + _edgeBuffer;
        final bottomContentPad = bottomBarHeight + _edgeBuffer;
        final innerWidth = math.max(
          constraints.maxWidth - _horizontalPadding * 2,
          cell.width,
        );
        final innerHeight = math.max(
          constraints.maxHeight - topContentPad - bottomContentPad,
          cell.height,
        );
        final cols = (innerWidth / cell.width).floor().clamp(40, 300);
        final rows = (innerHeight / cell.height).floor().clamp(6, 200);
        // 视口高度取整为行高整数倍：把 < 一行高的残差并入 TerminalView
        // 底部 padding，maxScrollExtent 即恒为整行倍数；同时允许滚出视口
        // 的历史行渲染到顶部/底部渐隐区，避免被硬边生硬裁切。
        final leftover = math.max(innerHeight - rows * cell.height, 0.0);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _handleResize(cols, rows);
        });
        final terminal = active!.terminal;
        final selection = _terminalController.selection;
        final bg = terminalTheme.background;
        final topFadeHeight = topInset + _edgeBuffer + 10;
        final bottomFadeHeight = bottomBarHeight + _edgeBuffer + 12;
        // 复制工具条按选区包围盒定位（悬在选区上方/手柄下方），不遮挡选中内容。
        final copyBarPlacement =
            _showCopyBar && !_searchOpen && _pressOrigin != null
            ? _copyBarPlacement(
                terminal,
                constraints.biggest,
                topBound: topInset + 6,
                bottomBound: constraints.maxHeight - bottomBarHeight - 6,
              )
            : null;
        return Stack(
          key: _terminalAreaKey,
          children: [
            Positioned.fill(
              child: Listener(
                onPointerDown: _onPointerDown,
                onPointerMove: _onPointerMove,
                onPointerUp: _onPointerUp,
                onPointerCancel: _onPointerUp,
                child: Container(
                  color: bg,
                  padding: const EdgeInsets.symmetric(
                    horizontal: _horizontalPadding,
                  ),
                  child: MediaQuery(
                    // TerminalView 内部把 MediaQuery.padding 交给 RenderTerminal._padding
                    // （允许滚出视口的行绘制到渐隐区），而 widget.padding 只是外层 Container
                    // 硬裁剪。因此这里用 MediaQuery.padding 传精确的上下留白，避免双重留白与硬边。
                    data: MediaQuery.of(context).copyWith(
                      padding: EdgeInsets.only(
                        top: topContentPad,
                        bottom: bottomContentPad + leftover,
                      ),
                    ),
                    child: TerminalView(
                      terminal,
                      key: ObjectKey(terminal),
                      controller: _terminalController,
                      focusNode: _focusNode,
                      scrollController: _scrollController,
                      padding: EdgeInsets.zero,
                      // 默认不弹键盘：点按抬起时由 _onPointerUp 打开。
                      hardwareKeyboardOnly: false,
                      textStyle: _terminalStyle,
                      theme: terminalTheme,
                    ),
                  ),
                ),
              ),
            ),
            // 顶部渐隐遮罩：让滚过 AppBar 边缘的终端内容平滑过渡而非硬裁切。
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: topFadeHeight,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        bg,
                        bg.withValues(alpha: 0.92),
                        bg.withValues(alpha: 0.36),
                        bg.withValues(alpha: 0),
                      ],
                      stops: [
                        0.0,
                        topInset > 0
                            ? ((topInset - 6) / topFadeHeight).clamp(0.0, 0.85)
                            : 0.15,
                        topInset > 0
                            ? ((topInset + 5) / topFadeHeight).clamp(0.0, 0.95)
                            : 0.55,
                        1.0,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // 底部渐隐遮罩：让滚过底部工具栏/键盘边缘的终端内容平滑过渡而非硬裁切。
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: bottomFadeHeight,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        bg,
                        bg.withValues(alpha: 0.94),
                        bg.withValues(alpha: 0.38),
                        bg.withValues(alpha: 0),
                      ],
                      stops: [
                        0.0,
                        bottomBarHeight > 0
                            ? ((bottomBarHeight - 4) / bottomFadeHeight).clamp(
                                0.0,
                                0.85,
                              )
                            : 0.15,
                        bottomBarHeight > 0
                            ? ((bottomBarHeight + 8) / bottomFadeHeight).clamp(
                                0.0,
                                0.95,
                              )
                            : 0.55,
                        1.0,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (selection != null && !_searchOpen) ...[
              ..._selectionOverlays(terminal),
              _selectionHandle(terminal, cell: selection.begin, isStart: true),
              _selectionHandle(terminal, cell: selection.end, isStart: false),
            ],
            if (_searchOpen)
              Positioned(
                left: 12,
                right: 12,
                top: topInset + 8,
                child: _TerminalSearchBar(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  matchCount: _searchMatches.length,
                  currentIndex: _searchCursor,
                  onChanged: (q) => _runSearch(terminal, q),
                  onPrev: () => _jumpToMatch(terminal, _searchCursor - 1),
                  onNext: () => _jumpToMatch(terminal, _searchCursor + 1),
                  onClose: () {
                    _searchFocusNode.unfocus();
                    setState(() {
                      _searchOpen = false;
                      _searchController.clear();
                      _searchMatches = const [];
                    });
                    _terminalController.clearSelection();
                  },
                ),
              ),
            if (copyBarPlacement != null)
              _anchorMenu(
                context,
                anchor: copyBarPlacement.$1,
                top: copyBarPlacement.$2,
                minTop: topInset + 6,
                maxBottom: constraints.maxHeight - bottomBarHeight - 6,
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
                minTop: topInset + 6,
                maxBottom: constraints.maxHeight - bottomBarHeight - 6,
                maxWidth: constraints.maxWidth,
                items: [('粘贴', () => _pasteClipboard(terminal))],
              ),
          ],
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
    final pos = rootBox.globalToLocal(
      rt.localToGlobal(rt.getOffset(CellOffset(cell.x, cell.y + 1))),
    );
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
      rt.localToGlobal(rt.getOffset(CellOffset(span.begin.x, span.begin.y))),
    );
    final bottomRight = rootBox.globalToLocal(
      rt.localToGlobal(rt.getOffset(CellOffset(span.end.x, span.end.y + 1))),
    );
    return Rect.fromPoints(topLeft, bottomRight);
  }

  /// 复制工具条位置：水平取选区包围盒中心，垂直优先悬在选区上方
  /// （Termius 式，不遮挡选中内容）；上方放不下且下方有空间则放到液滴
  /// 手柄之下；全选等上下均放不下时贴可视区顶部（允许遮挡，兜底）。
  (Offset, double)? _copyBarPlacement(
    Terminal terminal,
    Size viewport, {
    required double topBound,
    required double bottomBound,
  }) {
    final rect = _selectionRect(terminal);
    if (rect == null) return null;
    const menuHeight = 36.0;
    const gap = 8.0;
    // 液滴手柄悬在选区行下方 2..38px，下方摆放需先让过手柄。
    const handleClearance = 38.0;
    final anchor = Offset(rect.center.dx, rect.top);
    final aboveTop = rect.top - menuHeight - gap;
    if (aboveTop >= topBound) return (anchor, aboveTop);
    final belowTop = rect.bottom + handleClearance + gap;
    if (belowTop + menuHeight <= bottomBound) {
      return (anchor, belowTop);
    }
    return (anchor, math.max(topBound, aboveTop));
  }

  /// Termius 式上下文菜单：悬浮胶囊（越界时收敛进可视区）。
  /// [anchor] 为菜单水平中心；[top] 给出时直接作为菜单顶部 y
  /// （复制条按选区定位），缺省锚在按点上方（粘贴气泡）。
  Widget _anchorMenu(
    BuildContext context, {
    required Offset anchor,
    double? top,
    required double minTop,
    required double maxBottom,
    required double maxWidth,
    required List<(String, VoidCallback)> items,
  }) {
    final p = EizhuPalette.of(context);
    const itemWidth = 64.0;
    const itemHeight = 36.0;
    final menuWidth = items.length * itemWidth;
    final left = math.max(
      12.0,
      math.min(anchor.dx - menuWidth / 2, maxWidth - menuWidth - 12.0),
    );
    final maxTop = math.max(minTop, maxBottom - itemHeight);
    final topY = (top ?? (anchor.dy - itemHeight - 12)).clamp(minTop, maxTop);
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
                          color: p.fg2,
                        ),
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

  Widget _errorBody(
    BuildContext context,
    String message, {
    ProfileEntity? profile,
    List<GroupEntity> groups = const [],
  }) {
    final p = EizhuPalette.of(context);
    final ext = EizhuExt.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(EizhuTokens.spaceLg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: ext.redBg,
                  borderRadius: BorderRadius.circular(EizhuTokens.radiusXl),
                ),
                child: Icon(
                  LucideIcons.triangleAlert,
                  size: 26,
                  color: ext.red,
                ),
              ),
              const SizedBox(height: EizhuTokens.spaceMd),
              Text(
                '无法连接服务器',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: p.fg,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, height: 1.5, color: p.fg3),
              ),
              const SizedBox(height: EizhuTokens.spaceLg),
              Wrap(
                spacing: EizhuTokens.spaceSm,
                runSpacing: EizhuTokens.spaceXs,
                alignment: WrapAlignment.center,
                children: [
                  EzBusyButton(
                    label: '重试连接',
                    expand: false,
                    onPressed: _reconnect,
                  ),
                  if (profile != null)
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              ProfileEditPage(profile: profile, groups: groups),
                        ),
                      ),
                      icon: const Icon(LucideIcons.squarePen, size: 16),
                      label: const Text('编辑配置'),
                    ),
                ],
              ),
            ],
          ),
        ),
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
  final Color fg;
  final Color fg3;

  const _AppBarTitle({
    required this.profile,
    required this.fg,
    required this.fg3,
  });

  @override
  Widget build(BuildContext context) {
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
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
        if (profile != null)
          Text(
            '${profile.username}@${profile.host}:${profile.port}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: EizhuTheme.mono(context, size: 11.5, color: fg3),
          ),
      ],
    );
  }
}

/// 会话断开后的底部重连提示条。
class _DisconnectedBar extends StatelessWidget {
  const _DisconnectedBar({
    required this.backgroundColor,
    required this.keyboardVisible,
    required this.onReconnect,
  });

  final Color backgroundColor;
  final bool keyboardVisible;
  final VoidCallback onReconnect;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return SafeArea(
      top: false,
      bottom: !keyboardVisible,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: EizhuTokens.spaceMd,
          vertical: EizhuTokens.spaceXs,
        ),
        child: Row(
          children: [
            Icon(LucideIcons.unplug, size: 16, color: p.fg4),
            const SizedBox(width: EizhuTokens.spaceXs),
            Expanded(
              child: Text(
                '会话已断开，历史输出已保留',
                style: TextStyle(fontSize: 13, color: p.fg3),
              ),
            ),
            FilledButton.icon(
              onPressed: onReconnect,
              icon: const Icon(LucideIcons.rotateCcw, size: 15),
              label: const Text('重新连接'),
            ),
          ],
        ),
      ),
    );
  }
}

/// 底部键盘入口、片段/粘贴快捷按钮与可横滑的终端快捷键（支持 CTRL 组合模式）。
class _TerminalToolbar extends StatefulWidget {
  final Color backgroundColor;
  final bool isDark;
  final ValueChanged<String> onSend;
  final VoidCallback onKeyboard;
  final VoidCallback onSnippets;
  final VoidCallback onPaste;
  final bool keyboardVisible;

  const _TerminalToolbar({
    required this.backgroundColor,
    required this.isDark,
    required this.onSend,
    required this.onKeyboard,
    required this.onSnippets,
    required this.onPaste,
    required this.keyboardVisible,
  });

  @override
  State<_TerminalToolbar> createState() => _TerminalToolbarState();
}

class _TerminalToolbarState extends State<_TerminalToolbar> {
  bool _ctrlMode = false;

  static const _normalKeys = <(String, String)>[
    ('ESC', '\x1b'),
    ('TAB', '\t'),
    ('^C', '\x03'),
    ('↑', '\x1b[A'),
    ('↓', '\x1b[B'),
    ('←', '\x1b[D'),
    ('→', '\x1b[C'),
    ('|', '|'),
    ('/', '/'),
    ('-', '-'),
    ('~', '~'),
    ('HOME', '\x1b[H'),
    ('END', '\x1b[F'),
    ('PGUP', '\x1b[5~'),
    ('PGDN', '\x1b[6~'),
  ];

  static const _ctrlKeys = <(String, String)>[
    ('^C', '\x03'),
    ('^D', '\x04'),
    ('^Z', '\x1a'),
    ('^L', '\x0c'),
    ('^A', '\x01'),
    ('^E', '\x05'),
    ('^R', '\x12'),
    ('^W', '\x17'),
    ('^U', '\x15'),
    ('^K', '\x0b'),
    ('^B', '\x02'),
    ('^X', '\x18'),
    ('^O', '\x0f'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final keys = _ctrlMode ? _ctrlKeys : _normalKeys;
    final keyChipBg = Color.lerp(
      widget.backgroundColor,
      widget.isDark ? Colors.white : Colors.black,
      widget.isDark ? 0.08 : 0.06,
    )!;
    return SafeArea(
      top: false,
      bottom: !widget.keyboardVisible,
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 6, right: 2),
              child: IconButton.filledTonal(
                tooltip: widget.keyboardVisible ? '收起键盘' : '显示键盘',
                style: IconButton.styleFrom(
                  backgroundColor: keyChipBg,
                  foregroundColor: p.fg,
                ),
                onPressed: widget.onKeyboard,
                icon: Icon(
                  widget.keyboardVisible
                      ? Icons.keyboard_hide_outlined
                      : Icons.keyboard_outlined,
                  size: 20,
                ),
              ),
            ),
            IconButton(
              tooltip: '命令片段',
              onPressed: widget.onSnippets,
              icon: Icon(LucideIcons.code, size: 19, color: p.fg2),
            ),
            IconButton(
              tooltip: '粘贴',
              onPressed: widget.onPaste,
              icon: Icon(LucideIcons.clipboardPaste, size: 18, color: p.fg2),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Material(
                color: _ctrlMode ? p.accent : keyChipBg,
                borderRadius: BorderRadius.circular(EizhuTokens.radiusMd),
                child: InkWell(
                  borderRadius: BorderRadius.circular(EizhuTokens.radiusMd),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _ctrlMode = !_ctrlMode);
                  },
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    child: Text(
                      'CTRL',
                      style: EizhuTheme.mono(
                        context,
                        size: 11.5,
                        weight: FontWeight.w600,
                        color: _ctrlMode
                            ? Theme.of(context).colorScheme.onTertiary
                            : p.fg,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.transparent,
                    Colors.white,
                    Colors.white,
                    Colors.transparent,
                  ],
                  stops: [0.0, 0.04, 0.94, 1.0],
                ).createShader(bounds),
                blendMode: BlendMode.dstIn,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(4, 10, 12, 10),
                  children: [
                    for (final (label, seq) in keys)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Material(
                          color: _ctrlMode ? p.accentBg : keyChipBg,
                          borderRadius: BorderRadius.circular(
                            EizhuTokens.radiusMd,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              EizhuTokens.radiusMd,
                            ),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.onSend(seq);
                              if (_ctrlMode) {
                                setState(() => _ctrlMode = false);
                              }
                            },
                            child: Container(
                              constraints: const BoxConstraints(minWidth: 42),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                label,
                                style: EizhuTheme.mono(
                                  context,
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: _ctrlMode ? p.accent : p.fg,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 终端内命令片段选择弹层。
class _TerminalSnippetsSheet extends ConsumerStatefulWidget {
  const _TerminalSnippetsSheet({required this.onSend});

  final void Function(String command, {required bool execute}) onSend;

  @override
  ConsumerState<_TerminalSnippetsSheet> createState() =>
      _TerminalSnippetsSheetState();
}

class _TerminalSnippetsSheetState
    extends ConsumerState<_TerminalSnippetsSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final snippets =
        ref.watch(snippetsProvider).asData?.value ?? const <SnippetEntity>[];
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? snippets
        : snippets.where((s) {
            return s.name.toLowerCase().contains(q) ||
                s.content.toLowerCase().contains(q) ||
                s.description.toLowerCase().contains(q);
          }).toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          EizhuTokens.spaceLg,
          EizhuTokens.spaceSm,
          EizhuTokens.spaceLg,
          EizhuTokens.spaceLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (snippets.isNotEmpty) ...[
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: '搜索片段（点击直接执行）',
                  prefixIcon: Icon(LucideIcons.search, size: 17),
                ),
              ),
              const SizedBox(height: EizhuTokens.spaceSm),
            ],
            Flexible(
              child: snippets.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: EizhuTokens.spaceLg,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '还没有保存命令片段',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: p.fg,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '保存常用运维命令后，可在此一键发送',
                            style: TextStyle(fontSize: 13, color: p.fg4),
                          ),
                          const SizedBox(height: EizhuTokens.spaceMd),
                          FilledButton.icon(
                            onPressed: () => showSnippetEditSheet(context),
                            icon: const Icon(LucideIcons.plus, size: 17),
                            label: const Text('新建片段'),
                          ),
                        ],
                      ),
                    )
                  : filtered.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(EizhuTokens.spaceLg),
                      child: Center(
                        child: Text(
                          '无匹配片段',
                          style: TextStyle(fontSize: 13.5, color: p.fg4),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: EizhuTokens.spaceXs),
                      itemBuilder: (context, index) {
                        final s = filtered[index];
                        return EzPanel(
                          padding: EdgeInsets.zero,
                          color: p.elevated,
                          child: EzListRow(
                            icon: LucideIcons.play,
                            iconColor: p.accent,
                            title: s.name,
                            subtitle: s.content.replaceAll('\n', ' ↵ '),
                            subtitleMono: true,
                            showChevron: false,
                            trailing: IconButton(
                              tooltip: '仅插入（不自动回车）',
                              icon: Icon(
                                LucideIcons.arrowUpLeft,
                                size: 16,
                                color: p.fg3,
                              ),
                              onPressed: () {
                                Navigator.of(context).pop();
                                widget.onSend(s.content, execute: false);
                              },
                            ),
                            onTap: () {
                              Navigator.of(context).pop();
                              widget.onSend(s.content, execute: true);
                            },
                            borderRadius: BorderRadius.circular(
                              EizhuTokens.radiusLg,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 终端内悬浮搜索条（搜索回看缓冲、显示命中计数并前后跳转）。
class _TerminalSearchBar extends StatelessWidget {
  const _TerminalSearchBar({
    required this.controller,
    required this.focusNode,
    required this.matchCount,
    required this.currentIndex,
    required this.onChanged,
    required this.onPrev,
    required this.onNext,
    required this.onClose,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final int matchCount;
  final int currentIndex;
  final ValueChanged<String> onChanged;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final hasQuery = controller.text.trim().isNotEmpty;
    return Material(
      color: p.overlay,
      elevation: 6,
      borderRadius: BorderRadius.circular(EizhuTokens.radiusLg),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          children: [
            Icon(LucideIcons.search, size: 16, color: p.fg4),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                onChanged: onChanged,
                onSubmitted: (_) => onNext(),
                style: EizhuTheme.mono(context, size: 13, color: p.fg),
                decoration: InputDecoration(
                  hintText: '搜索终端输出…',
                  hintStyle: TextStyle(fontSize: 13, color: p.fg4),
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
            if (hasQuery)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  matchCount == 0 ? '0/0' : '${currentIndex + 1}/$matchCount',
                  style: EizhuTheme.mono(context, size: 11.5, color: p.fg3),
                ),
              ),
            IconButton(
              tooltip: '上一处',
              visualDensity: VisualDensity.compact,
              onPressed: matchCount > 0 ? onPrev : null,
              icon: const Icon(LucideIcons.chevronUp, size: 17),
            ),
            IconButton(
              tooltip: '下一处',
              visualDensity: VisualDensity.compact,
              onPressed: matchCount > 0 ? onNext : null,
              icon: const Icon(LucideIcons.chevronDown, size: 17),
            ),
            IconButton(
              tooltip: '关闭搜索',
              visualDensity: VisualDensity.compact,
              onPressed: onClose,
              icon: const Icon(LucideIcons.x, size: 17),
            ),
          ],
        ),
      ),
    );
  }
}

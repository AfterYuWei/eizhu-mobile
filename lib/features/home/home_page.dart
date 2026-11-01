import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/ui/widgets.dart';
import '../credentials/vaults_view.dart';
import '../servers/servers_view.dart';
import '../sessions/sessions_view.dart';
import '../settings/settings_view.dart';

/// 主界面：悬浮胶囊底部导航 + 可横滑页面（TG 同款：点按与手势都触发
/// 页面左右滑动动画），各 tab 经 KeepAlive 保持状态。
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _tab = 0;
  final PageController _pageController = PageController();

  /// 服务器页搜索（Termius 式：标题栏点放大镜进入，列表实时过滤）。
  final ValueNotifier<String> _serverSearch = ValueNotifier('');
  final TextEditingController _searchController = TextEditingController();
  bool _searching = false;

  static const _titles = ['服务器', '会话', '凭据', '设置'];
  static const _switchDuration = Duration(milliseconds: 280);

  @override
  void dispose() {
    _pageController.dispose();
    _serverSearch.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _enterSearch() => setState(() => _searching = true);

  void _exitSearch() {
    _searchController.clear();
    _serverSearch.value = '';
    setState(() => _searching = false);
  }

  void _goTo(int i) {
    // 相邻页做滑动动画；跨页直接切换（TG 同款：跳页不滚过中间页）。
    final int current = _pageController.hasClients
        ? _pageController.page!.round()
        : 0;
    if ((i - current).abs() <= 1) {
      _pageController.animateToPage(
        i,
        duration: _switchDuration,
        curve: Curves.easeOutCubic,
      );
    } else {
      _pageController.jumpToPage(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return Scaffold(
      // 内容延伸到悬浮 dock 之下（TG 同款，列表从 dock 下方滚过）。
      extendBody: true,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: _searching
            ? IconButton(
                icon: const Icon(LucideIcons.arrowLeft),
                tooltip: '取消搜索',
                onPressed: _exitSearch,
              )
            : null,
        title: _searching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (v) => _serverSearch.value = v.trim(),
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w500,
                  color: p.fg,
                ),
                decoration: const InputDecoration(
                  hintText: '搜索服务器',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                ),
              )
            : Text(_titles[_tab]),
        actions: [
          if (_tab == 0 && !_searching) ...[
            // 片段入口（原底部 tab 移入标题栏，独立页打开）；搜索在其右、位置不变。
            IconButton(
              icon: const Icon(LucideIcons.code),
              tooltip: '片段',
              onPressed: () => context.push('/snippets'),
            ),
            IconButton(
              icon: const Icon(LucideIcons.search),
              tooltip: '搜索',
              onPressed: _enterSearch,
            ),
          ],
        ],
      ),
      body: PageView(
        controller: _pageController,
        onPageChanged: (i) {
          if (_searching) _exitSearch();
          setState(() => _tab = i);
        },
        children: [
          _KeepAlive(child: ServersView(search: _serverSearch)),
          const _KeepAlive(child: SessionsView()),
          const _KeepAlive(child: VaultsView()),
          const _KeepAlive(child: SettingsView()),
        ],
      ),
      bottomNavigationBar: EzNavBar(
        currentIndex: _tab,
        onTap: _goTo,
        items: const [
          EzNavItem(icon: LucideIcons.server, label: '服务器'),
          EzNavItem(icon: LucideIcons.terminal, label: '会话'),
          EzNavItem(icon: LucideIcons.keyRound, label: '凭据'),
          EzNavItem(icon: LucideIcons.settings, label: '设置'),
        ],
      ),
    );
  }
}

/// 包一层 KeepAlive，使 PageView 中不可见的 tab 保持挂载（保留滚动位置等状态）。
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/ui/widgets.dart';
import '../credentials/vaults_view.dart';
import '../servers/servers_view.dart';
import '../sessions/sessions_view.dart';
import '../settings/settings_view.dart';

/// 窄屏主页，底部导航与横滑共用页面状态。
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _tab = 0;
  final PageController _pageController = PageController();

  final ValueNotifier<String> _serverSearch = ValueNotifier('');
  final TextEditingController _searchController = TextEditingController();

  static const _titles = ['服务器', '会话', '凭据', '设置'];
  static const _switchDuration = Duration(milliseconds: 280);

  @override
  void dispose() {
    _pageController.dispose();
    _serverSearch.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _goTo(int i) {
    if (!_pageController.hasClients) return;
    FocusScope.of(context).unfocus();
    final current = _pageController.page!.round();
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
    final text = Theme.of(context).textTheme;
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: EizhuTokens.spaceMd + 4,
        automaticallyImplyLeading: false,
        title: Text(_titles[_tab], style: text.displaySmall),
        actions: [
          if (_tab == 0)
            Padding(
              padding: const EdgeInsets.only(right: EizhuTokens.spaceMd),
              child: IconButton.filledTonal(
                icon: const Icon(LucideIcons.code, size: 20),
                tooltip: '片段',
                onPressed: () => context.push('/snippets'),
              ),
            ),
        ],
        bottom: _tab == 0
            ? PreferredSize(
                preferredSize: const Size.fromHeight(60),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onTapOutside: (_) => FocusScope.of(context).unfocus(),
                    onChanged: (value) {
                      _serverSearch.value = value.trim();
                      setState(() {});
                    },
                    decoration: InputDecoration(
                      hintText: '搜索服务器或地址',
                      prefixIcon: const Icon(LucideIcons.search, size: 19),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: '清除搜索',
                              onPressed: () {
                                _searchController.clear();
                                _serverSearch.value = '';
                                setState(() {});
                              },
                              icon: const Icon(LucideIcons.x, size: 18),
                            ),
                    ),
                  ),
                ),
              )
            : null,
      ),
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) {
          if (index != 0) FocusScope.of(context).unfocus();
          setState(() => _tab = index);
        },
        children: [
          _KeepAlive(child: ServersView(search: _serverSearch)),
          _KeepAlive(child: SessionsView(onBrowseServers: () => _goTo(0))),
          const _KeepAlive(child: VaultsView()),
          const _KeepAlive(child: SettingsView()),
        ],
      ),
      bottomNavigationBar: keyboardVisible
          ? null
          : NavigationBarTheme(
              data: NavigationBarThemeData(
                backgroundColor: p.panel,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                indicatorColor: p.active,
                iconTheme: WidgetStateProperty.resolveWith(
                  (states) => IconThemeData(
                    size: 21,
                    color: states.contains(WidgetState.selected) ? p.fg : p.fg3,
                  ),
                ),
                labelTextStyle: WidgetStateProperty.resolveWith(
                  (states) => text.labelMedium?.copyWith(
                    color: states.contains(WidgetState.selected) ? p.fg : p.fg3,
                    fontWeight: states.contains(WidgetState.selected)
                        ? FontWeight.w600
                        : FontWeight.w500,
                  ),
                ),
              ),
              child: NavigationBar(
                height: 66,
                selectedIndex: _tab,
                onDestinationSelected: _goTo,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(LucideIcons.server),
                    label: '服务器',
                  ),
                  NavigationDestination(
                    icon: Icon(LucideIcons.terminal),
                    label: '会话',
                  ),
                  NavigationDestination(
                    icon: Icon(LucideIcons.keyRound),
                    label: '凭据',
                  ),
                  NavigationDestination(
                    icon: Icon(LucideIcons.settings),
                    label: '设置',
                  ),
                ],
              ),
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

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/ui/widgets.dart';
import '../credentials/vaults_view.dart';
import '../servers/servers_view.dart';
import '../sessions/sessions_view.dart';
import '../settings/settings_view.dart';
import 'ios_home_tab_bar.dart';
import 'phone_navigation_dock.dart';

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

  static const _destinations = [
    (icon: LucideIcons.server, label: '服务器'),
    (icon: LucideIcons.terminal, label: '会话'),
    (icon: LucideIcons.keyRound, label: '凭据'),
    (icon: LucideIcons.settings, label: '设置'),
  ];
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
    final text = Theme.of(context).textTheme;
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: EizhuTokens.spaceMd + 4,
        automaticallyImplyLeading: false,
        title: Text(_destinations[_tab].label, style: text.displaySmall),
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
      body: Builder(
        builder: (context) {
          // Scaffold exposes the height of the floating dock as bottom padding.
          final bottomInset = MediaQuery.paddingOf(context).bottom;
          return PageView(
            controller: _pageController,
            onPageChanged: (index) {
              if (index != 0) FocusScope.of(context).unfocus();
              setState(() => _tab = index);
            },
            children: [
              _KeepAlive(
                child: ServersView(
                  search: _serverSearch,
                  bottomInset: bottomInset,
                ),
              ),
              _KeepAlive(
                child: SessionsView(
                  onBrowseServers: () => _goTo(0),
                  bottomInset: bottomInset,
                ),
              ),
              _KeepAlive(child: VaultsView(bottomInset: bottomInset)),
              _KeepAlive(child: SettingsView(bottomInset: bottomInset)),
            ],
          );
        },
      ),
      bottomNavigationBar: keyboardVisible
          ? null
          : !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
          ? IosHomeTabBar(
              labels: [for (final tab in _destinations) tab.label],
              selectedIndex: _tab,
              onSelected: _goTo,
              brightness: Theme.of(context).brightness,
            )
          : PhoneNavigationDock(
              destinations: _destinations,
              selectedIndex: _tab,
              onSelected: _goTo,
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

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/settings/app_l10n.dart';
import '../../core/settings/app_settings.dart';
import '../../core/ui/widgets.dart';
import '../credentials/vaults_view.dart';
import '../servers/group_sheet.dart';
import '../servers/quick_connect_sheet.dart';
import '../servers/servers_view.dart';
import '../servers/ssh_config_import.dart';
import '../sessions/sessions_view.dart';
import '../settings/settings_view.dart';
import '../terminal/session_registry.dart';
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
    final lang = ref.watch(appSettingsProvider.select((s) => s.language));
    final l10n = AppL10n.of(context, lang);
    final destinations = [
      (icon: LucideIcons.server, label: l10n.t('服务器', 'Servers')),
      (icon: LucideIcons.terminal, label: l10n.t('会话', 'Sessions')),
      (icon: LucideIcons.keyRound, label: l10n.t('凭据', 'Vaults')),
      (icon: LucideIcons.settings, label: l10n.t('设置', 'Settings')),
    ];
    final sessionCount = _tab == 1
        ? ref.watch(sessionRegistryProvider.select((s) => s.length))
        : 0;
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: EizhuTokens.spaceMd + 4,
        automaticallyImplyLeading: false,
        title: Text(destinations[_tab].label, style: text.displaySmall),
        actions: [
          if (_tab == 0) ...[
            IconButton.filledTonal(
              icon: const Icon(LucideIcons.zap, size: 19),
              tooltip: l10n.t('快速连接', 'Quick Connect'),
              onPressed: () => showQuickConnectSheet(context),
            ),
            const SizedBox(width: EizhuTokens.spaceXs),
            IconButton.filledTonal(
              icon: const Icon(LucideIcons.code, size: 19),
              tooltip: l10n.t('片段', 'Snippets'),
              onPressed: () => context.push('/snippets'),
            ),
            const SizedBox(width: EizhuTokens.spaceXs),
            Padding(
              padding: const EdgeInsets.only(right: EizhuTokens.spaceMd),
              child: PopupMenuButton<String>(
                tooltip: l10n.t('更多操作', 'More'),
                onSelected: (value) {
                  if (value == 'group') {
                    showGroupEditSheet(context);
                  } else if (value == 'import') {
                    showSshConfigImportSheet(context);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'group',
                    child: Text(l10n.t('新建分组', 'New Group')),
                  ),
                  PopupMenuItem(
                    value: 'import',
                    child: Text(l10n.t('导入 SSH Config', 'Import SSH Config')),
                  ),
                ],
                child: AbsorbPointer(
                  child: IconButton.filledTonal(
                    onPressed: () {},
                    icon: const Icon(LucideIcons.ellipsis, size: 19),
                  ),
                ),
              ),
            ),
          ],
          if (_tab == 1 && sessionCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: EizhuTokens.spaceMd),
              child: IconButton.filledTonal(
                icon: const Icon(LucideIcons.unplug, size: 19),
                tooltip: l10n.t('断开全部会话', 'Disconnect All'),
                onPressed: () async {
                  final confirmed = await ezConfirmDialog(
                    context,
                    title: l10n.t('断开全部会话', 'Disconnect All Sessions'),
                    message: l10n.t(
                      '确定断开并移除全部 $sessionCount 个会话？',
                      'Disconnect and remove all $sessionCount sessions?',
                    ),
                    confirmLabel: l10n.t('全部断开', 'Disconnect All'),
                    danger: true,
                  );
                  if (confirmed) {
                    await ref.read(sessionRegistryProvider.notifier).clearAll();
                  }
                },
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
                      hintText: l10n.t('搜索服务器或地址', 'Search hosts or addresses'),
                      prefixIcon: const Icon(LucideIcons.search, size: 19),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l10n.t('清除搜索', 'Clear'),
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
          final fadeBottom = keyboardVisible ? 0.0 : (bottomInset * 0.45);
          Widget wrapTab(Widget child) => _KeepAlive(
            child: EzEdgeFade(
              topInset: 0,
              bottomInset: fadeBottom,
              fadeExtent: 18,
              child: child,
            ),
          );
          return PageView(
            controller: _pageController,
            onPageChanged: (index) {
              if (index != 0) FocusScope.of(context).unfocus();
              setState(() => _tab = index);
            },
            children: [
              wrapTab(
                ServersView(search: _serverSearch, bottomInset: bottomInset),
              ),
              wrapTab(
                SessionsView(
                  onBrowseServers: () => _goTo(0),
                  bottomInset: bottomInset,
                ),
              ),
              wrapTab(VaultsView(bottomInset: bottomInset)),
              wrapTab(SettingsView(bottomInset: bottomInset)),
            ],
          );
        },
      ),
      bottomNavigationBar: keyboardVisible
          ? null
          : !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
          ? IosHomeTabBar(
              labels: [for (final tab in destinations) tab.label],
              selectedIndex: _tab,
              onSelected: _goTo,
              brightness: Theme.of(context).brightness,
            )
          : PhoneNavigationDock(
              destinations: destinations,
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

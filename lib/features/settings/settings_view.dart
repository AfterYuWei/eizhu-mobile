import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/session.dart';
import '../../app/providers.dart';
import '../../core/settings/app_settings.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import 'about_page.dart';
import 'account_page.dart';
import 'appearance_page.dart';
import 'sync_page.dart';
import 'terminal_settings_page.dart';

/// 设置标签页：账号头部卡 + 二级菜单入口，对齐桌面端设置分类
/// （外观/终端/云同步/关于）。
/// 菜单形态不使用卡片与分割线——行即入口，内容在各二级页展开；
/// 账号以头部卡呈现（头像 + 邮箱 + 同步状态），点按进账号页。
class SettingsView extends ConsumerWidget {
  const SettingsView({super.key, this.bottomInset = 0});

  final double bottomInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final pending = session.authenticated
        ? ref.watch(pendingCountProvider).asData?.value
        : null;
    final conflicts = session.authenticated
        ? ref.watch(conflictCountProvider).asData?.value ?? 0
        : 0;
    final initialized =
        session.authenticated &&
        (ref.watch(syncInitializedProvider).asData?.value ?? false);
    final phase = initialized
        ? ref.watch(syncProgressProvider).asData?.value.phase ??
              SyncPhase.waiting
        : SyncPhase.waiting;
    final statusLabel = !session.authenticated
        ? '离线使用'
        : initialized
        ? syncStatusLabel(phase, pending, conflicts)
        : '未开启';
    final settings = ref.watch(appSettingsProvider);
    final ext = EizhuExt.of(context);

    final rowRadius = BorderRadius.circular(EizhuTokens.radiusLg);

    final statusPill = EzStatusPill(
      statusLabel,
      color: phase == SyncPhase.failed || conflicts > 0
          ? ext.red
          : (statusLabel == '已同步'
                ? ext.green
                : initialized
                ? ext.yellow
                : EizhuPalette.of(context).fg4),
    );

    Future<void> push(Widget page) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

    return ListView(
      padding: EdgeInsets.fromLTRB(
        EizhuTokens.spaceMd,
        EizhuTokens.spaceXs,
        EizhuTokens.spaceMd,
        EizhuTokens.spaceXl + bottomInset,
      ),
      children: [
        _AccountCard(
          email: session.email,
          userId: session.userId,
          statusPill: statusPill,
          onTap: () => push(const AccountPage()),
        ),
        const SizedBox(height: EizhuTokens.spaceSm),
        EzListRow(
          icon: LucideIcons.palette,
          title: '外观',
          subtitle: settings.themeModeLabel,
          borderRadius: rowRadius,
          onTap: () => push(const AppearancePage()),
        ),
        const SizedBox(height: EizhuTokens.spaceXxs),
        EzListRow(
          icon: LucideIcons.terminal,
          title: '终端',
          subtitle: '字体大小 ${_fmtSize(settings.terminalFontSize)}',
          borderRadius: rowRadius,
          onTap: () => push(const TerminalSettingsPage()),
        ),
        const SizedBox(height: EizhuTokens.spaceXxs),
        EzListRow(
          icon: LucideIcons.refreshCw,
          title: '云同步',
          subtitle: statusLabel,
          borderRadius: rowRadius,
          trailing: conflicts > 0
              ? EzStatusPill('$conflicts', color: ext.red)
              : null,
          onTap: () => push(const SyncPage()),
        ),
        const SizedBox(height: EizhuTokens.spaceXxs),
        EzListRow(
          icon: LucideIcons.info,
          title: '关于',
          borderRadius: rowRadius,
          onTap: () => push(const AboutPage()),
        ),
        if (session.authenticated) ...[
          const SizedBox(height: EizhuTokens.spaceLg),
          EzListRow(
            icon: LucideIcons.logOut,
            iconColor: ext.red,
            title: '退出登录',
            titleColor: ext.red,
            subtitle: '返回离线空间',
            showChevron: false,
            borderRadius: rowRadius,
            onTap: () => confirmAccountLogout(context, ref),
          ),
        ],
      ],
    );
  }
}

/// 账号头部卡：墨色圆头像 + 邮箱 + 用户 ID + 同步状态药丸。
/// 墨色块与主按钮同配对（primary/onPrimary），深色模式自动反转；
/// 按下轻微缩放回弹，呼应底部导航药丸的动效语言。
class _AccountCard extends StatefulWidget {
  const _AccountCard({
    required this.email,
    required this.userId,
    required this.statusPill,
    required this.onTap,
  });

  final String? email;
  final int? userId;
  final Widget statusPill;
  final VoidCallback onTap;

  @override
  State<_AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<_AccountCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final email = widget.email;
    final initial =
        email != null && email.isNotEmpty ? email[0].toUpperCase() : null;

    return AnimatedScale(
      scale: _pressed ? 0.98 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: EzPanel(
        padding: EdgeInsets.zero,
        radius: EizhuTokens.radiusXl,
        child: InkWell(
          borderRadius: BorderRadius.circular(EizhuTokens.radiusXl),
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: Padding(
            padding: const EdgeInsets.all(EizhuTokens.spaceMd),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: initial != null
                      ? Text(
                          initial,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: scheme.onPrimary,
                          ),
                        )
                      : Icon(LucideIcons.userRound,
                          size: 22, color: scheme.onPrimary),
                ),
                const SizedBox(width: EizhuTokens.spaceSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        email ?? '未登录',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: p.fg,
                        ),
                      ),
                      if (widget.userId != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          'ID · ${widget.userId}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              EizhuTheme.mono(context, size: 11.5, color: p.fg4),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: EizhuTokens.spaceSm),
                widget.statusPill,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _fmtSize(double size) =>
    size == size.roundToDouble() ? '${size.toInt()}' : '$size';

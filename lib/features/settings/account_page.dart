import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/session.dart';
import '../../core/ui/widgets.dart';
import 'settings_rows.dart';

Future<void> confirmAccountLogout(BuildContext context, WidgetRef ref) async {
  final confirmed = await ezConfirmDialog(
    context,
    title: '退出登录',
    message: '将断开当前连接并返回离线空间。再次登录此账号可继续使用账号本地数据。',
    confirmLabel: '退出',
    danger: true,
  );
  if (confirmed && context.mounted) {
    final navigator = Navigator.of(context, rootNavigator: true);
    try {
      await ref.read(sessionControllerProvider.notifier).logout();
      if (navigator.mounted) navigator.popUntil((route) => route.isFirst);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('无法清除登录状态，请重试')));
      }
    }
  }
}

/// 账号二级页：离线引导卡 / 账号摘要 + 登录、注册与退出。
class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final p = EizhuPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final email = session.email;
    final initial = email != null && email.isNotEmpty
        ? email[0].toUpperCase()
        : null;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('账号')),
      body: Builder(
        builder: (context) => EzEdgeFade(
          child: ListView(
            padding: ezFadeScrollPadding(context),
            children: [
              EzPanel(
                radius: EizhuTokens.radiusXl,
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
                          : Icon(
                              LucideIcons.userRound,
                              size: 22,
                              color: scheme.onPrimary,
                            ),
                    ),
                    const SizedBox(width: EizhuTokens.spaceSm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session.authenticated
                                ? (email ?? '已登录')
                                : '当前处于离线空间',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: p.fg,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            session.userId != null
                                ? '用户 ID · ${session.userId}'
                                : '数据仅保存在本机，登录后可开启端到端加密云同步。',
                            style: session.userId != null
                                ? EizhuTheme.mono(
                                    context,
                                    size: 11.5,
                                    color: p.fg4,
                                  )
                                : TextStyle(
                                    fontSize: 12.5,
                                    height: 1.45,
                                    color: p.fg4,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EizhuTokens.spaceMd),
              if (session.authenticated)
                EzPanel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: EizhuTokens.spaceMd,
                  ),
                  radius: EizhuTokens.radiusXl,
                  child: SettingsFieldRow(
                    title: '退出登录',
                    desc: '断开当前连接并返回离线空间',
                    danger: true,
                    onTap: () => confirmAccountLogout(context, ref),
                  ),
                )
              else ...[
                FilledButton(
                  onPressed: () => context.push('/login'),
                  child: const Text('登录账号'),
                ),
                const SizedBox(height: EizhuTokens.spaceSm),
                OutlinedButton(
                  onPressed: () => context.push('/register'),
                  child: const Text('注册新账号'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

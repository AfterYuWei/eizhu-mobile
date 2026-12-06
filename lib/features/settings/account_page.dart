import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

/// 账号二级页：账号摘要 + 退出登录。
class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final p = EizhuPalette.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('账号')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(EizhuTokens.spaceMd),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: EizhuTokens.spaceXs,
                vertical: EizhuTokens.spaceSm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.email ?? '未登录',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: p.fg,
                    ),
                  ),
                  if (session.userId != null)
                    Text(
                      '用户 ID ${session.userId}',
                      style: EizhuTheme.mono(context, size: 11.5, color: p.fg4),
                    ),
                ],
              ),
            ),
            const SizedBox(height: EizhuTokens.spaceLg),
            if (session.authenticated)
              SettingsFieldRow(
                title: '退出登录',
                desc: '返回离线空间',
                danger: true,
                onTap: () => confirmAccountLogout(context, ref),
              )
            else ...[
              SettingsFieldRow(title: '登录', onTap: () => context.go('/login')),
              SettingsFieldRow(
                title: '注册',
                onTap: () => context.go('/register'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

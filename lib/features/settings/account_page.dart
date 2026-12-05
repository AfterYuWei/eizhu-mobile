import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import 'settings_rows.dart';

Future<void> confirmAccountLogout(BuildContext context, WidgetRef ref) async {
  final pending = ref.read(pendingCountProvider).value;
  final detail = switch (pending) {
    null => '如有未上传修改，退出后会丢失。',
    > 0 => '还有 $pending 条修改未上传，退出后会丢失。',
    _ => '',
  };
  final confirmed = await ezConfirmDialog(
    context,
    title: '退出登录',
    message: '将清除本机的同步数据和凭据。$detail',
    confirmLabel: '退出',
    danger: true,
  );
  if (confirmed && context.mounted) {
    await ref.read(sessionControllerProvider.notifier).logout();
  }
}

/// 账号二级页：账号摘要 + 退出登录。
class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(pendingCountProvider);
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
            SettingsFieldRow(
              title: '退出登录',
              desc: '将清除本机所有同步数据与凭据',
              danger: true,
              onTap: () => confirmAccountLogout(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}

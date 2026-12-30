import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/settings/app_settings.dart';
import '../../core/ui/widgets.dart';
import '../../core/update/app_updates.dart';
import 'settings_rows.dart';
import 'update_notice.dart';

/// 关于二级页：产品信息、版本与同步协议。
class AboutPage extends ConsumerStatefulWidget {
  const AboutPage({super.key});

  @override
  ConsumerState<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends ConsumerState<AboutPage> {
  bool _checking = false;

  Future<void> _changeUpdateChannel(AppUpdateChannel? channel) async {
    if (channel == null ||
        channel == ref.read(appSettingsProvider).updateChannel) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await ref
          .read(appSettingsProvider.notifier)
          .setUpdateChannel(channel);
      if (saved) {
        if (messenger.mounted) messenger.clearSnackBars();
        return;
      }
    } on Exception catch (error) {
      debugPrint('无法保存更新通道：$error');
    }
    if (messenger.mounted) {
      messenger.showSnackBar(const SnackBar(content: Text('无法保存更新通道')));
    }
  }

  Future<void> _checkForUpdates() async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      await ref.read(appSettingsProvider.notifier).loaded;
      if (!mounted) return;
      final channel = ref.read(appSettingsProvider).updateChannel;
      final update = await ref.read(appUpdatesProvider).check(channel);
      if (!mounted || channel != ref.read(appSettingsProvider).updateChannel) {
        return;
      }
      if (update == null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('暂无可用更新')));
      } else {
        showUpdateNotice(context, update);
      }
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('检查更新失败，请稍后重试')));
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final channel = ref.watch(
      appSettingsProvider.select((s) => s.updateChannel),
    );
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('关于')),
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
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(
                          EizhuTokens.radiusLg,
                        ),
                      ),
                      child: Icon(
                        LucideIcons.squareTerminal,
                        size: 22,
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
                    const SizedBox(width: EizhuTokens.spaceSm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Eizhu Mobile',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: p.fg,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '端到端加密跨平台 SSH 客户端',
                            style: TextStyle(fontSize: 12.5, color: p.fg4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EizhuTokens.spaceMd),
              EzPanel(
                radius: EizhuTokens.radiusXl,
                padding: const EdgeInsets.symmetric(
                  horizontal: EizhuTokens.spaceMd,
                ),
                child: Column(
                  children: [
                    const SettingsFieldRow(
                      title: '版本',
                      trailing: _VersionBadge(),
                    ),
                    if (defaultTargetPlatform == TargetPlatform.android) ...[
                      const Divider(),
                      SettingsFieldRow(
                        title: '更新通道',
                        trailing: DropdownButtonHideUnderline(
                          child: DropdownButton<AppUpdateChannel>(
                            value: channel,
                            items: [
                              for (final option in AppUpdateChannel.values)
                                DropdownMenuItem(
                                  value: option,
                                  child: Text(option.label),
                                ),
                            ],
                            onChanged: _checking ? null : _changeUpdateChannel,
                          ),
                        ),
                      ),
                      const Divider(),
                      SettingsFieldRow(
                        title: '检查更新',
                        onTap: _checking ? null : _checkForUpdates,
                        trailing: _checking
                            ? const SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                LucideIcons.chevronRight,
                                size: 16,
                                color: p.fg5,
                              ),
                      ),
                    ],
                    const Divider(),
                    SettingsFieldRow(
                      title: '同步协议',
                      trailing: Text(
                        'master-v1 · sync v2',
                        style: EizhuTheme.mono(context, size: 12, color: p.fg4),
                      ),
                    ),
                    const Divider(),
                    SettingsFieldRow(
                      title: '加密算法',
                      trailing: Text(
                        'Argon2id · AES-256-GCM',
                        style: EizhuTheme.mono(context, size: 12, color: p.fg4),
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

/// 版本徽章（对齐桌面端 about-version-value：描边小圆角块）。
class _VersionBadge extends StatelessWidget {
  const _VersionBadge();

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        final version = snapshot.data?.version;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: p.active,
            borderRadius: BorderRadius.circular(EizhuTokens.radiusSm),
            border: Border.all(color: p.border),
          ),
          child: Text(
            version ?? '…',
            style: EizhuTheme.mono(context, size: 12, color: p.fg3),
          ),
        );
      },
    );
  }
}

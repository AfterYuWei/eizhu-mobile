import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/ui/widgets.dart';
import 'settings_rows.dart';

/// 关于二级页：产品信息、版本与同步协议。
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('关于')),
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
                    'Eizhu Mobile',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: p.fg,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '跨平台 SSH 客户端',
                    style: TextStyle(fontSize: 12.5, color: p.fg4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: EizhuTokens.spaceLg),
            const SettingsFieldRow(
              title: '版本',
              trailing: _VersionBadge(),
            ),
            SettingsFieldRow(
              title: '同步协议',
              trailing: Text(
                'master-v1 · sync v2',
                style: EizhuTheme.mono(context, size: 12, color: p.fg4),
              ),
            ),
          ],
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

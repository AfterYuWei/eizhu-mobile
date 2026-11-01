import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/settings/app_settings.dart';
import '../../core/ui/widgets.dart';
import 'settings_rows.dart';

/// 终端二级页：字体大小（预设选择，当前会话即时生效）。
class TerminalSettingsPage extends ConsumerWidget {
  const TerminalSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final size = settings.terminalFontSize;
    final p = EizhuPalette.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('终端')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(EizhuTokens.spaceMd),
          children: [
            // 字号实时预览：与终端视图同一份等宽字体。
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: EizhuTokens.spaceXs,
                vertical: EizhuTokens.spaceMd,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ssh user@host:22',
                    style: EizhuTheme.mono(context, size: size, color: p.fg),
                  ),
                  const SizedBox(height: EizhuTokens.spaceXxs),
                  Text(
                    'JetBrainsMono 预览',
                    style: TextStyle(fontSize: 12, color: p.fg4),
                  ),
                ],
              ),
            ),
            SettingsFieldRow(
              title: '字体大小',
              desc: '调整终端显示字号，当前会话即时生效',
              trailing: SettingsChevronValue(_fmtSize(size)),
              onTap: () => _pickSize(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  void _pickSize(BuildContext context, WidgetRef ref) {
    final current = ref.read(appSettingsProvider).terminalFontSize;
    final p = EizhuPalette.of(context);
    ezShowSheet<void>(
      context: context,
      title: '字体大小',
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(
          EizhuTokens.spaceLg,
          EizhuTokens.spaceXs,
          EizhuTokens.spaceLg,
          EizhuTokens.spaceLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final size in kTerminalFontSizeChoices)
              EzListRow(
                title: _fmtSize(size),
                showChevron: false,
                trailing: size == current
                    ? Icon(LucideIcons.check, size: 18, color: p.fg)
                    : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  ref
                      .read(appSettingsProvider.notifier)
                      .setTerminalFontSize(size);
                },
              ),
          ],
        ),
      ),
    );
  }
}

String _fmtSize(double size) =>
    size == size.roundToDouble() ? '${size.toInt()}' : '$size';

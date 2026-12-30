import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/settings/app_settings.dart';
import '../../core/ui/widgets.dart';
import '../terminal/terminal_themes.dart';
import 'settings_rows.dart';

/// 终端二级页：实时终端预览、配色方案（7 套内置主题）、明暗偏好、字体大小与自动重连。
class TerminalSettingsPage extends ConsumerWidget {
  const TerminalSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final size = settings.terminalFontSize;
    final termPref = settings.terminalTheme;
    final scheme = settings.terminalScheme;
    final p = EizhuPalette.of(context);
    final resolved = resolveTerminalTheme(
      context,
      scheme: scheme,
      preference: termPref,
    );
    final theme = resolved.theme;
    final sizeIdx = kTerminalFontSizeChoices.indexOf(size);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('终端')),
      body: Builder(
        builder: (context) => EzEdgeFade(
          child: ListView(
            padding: ezFadeScrollPadding(context),
            children: [
              // 实时终端预览卡片：使用真实 TerminalTheme 色彩与 JetBrainsMono 字号。
              Container(
                padding: const EdgeInsets.all(EizhuTokens.spaceMd),
                decoration: BoxDecoration(
                  color: theme.background,
                  borderRadius: BorderRadius.circular(EizhuTokens.radiusXl),
                  border: Border.all(color: p.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontFamily: EizhuTokens.mono,
                          fontSize: size,
                          height: 1.45,
                          color: theme.foreground,
                        ),
                        children: [
                          TextSpan(
                            text: 'ops@prod-01',
                            style: TextStyle(
                              color: theme.green,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          TextSpan(
                            text: ':',
                            style: TextStyle(color: theme.brightBlack),
                          ),
                          TextSpan(
                            text: '~/app',
                            style: TextStyle(color: theme.cyan),
                          ),
                          const TextSpan(text: '\$ df -h /'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '/dev/nvme0n1p1  80G  24G  52G  32% /',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: EizhuTokens.mono,
                        fontSize: size,
                        height: 1.45,
                        color: theme.brightBlack,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EizhuTokens.spaceMd),
              const EzSectionHeader('配色方案'),
              SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: TerminalColorSchemeId.values.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: EizhuTokens.spaceXs),
                  itemBuilder: (context, index) {
                    final item = TerminalColorSchemeId.values[index];
                    final preview = resolveTerminalTheme(
                      context,
                      scheme: item,
                      preference: termPref,
                    ).theme;
                    final selected = scheme == item;
                    return InkWell(
                      borderRadius: BorderRadius.circular(EizhuTokens.radiusLg),
                      onTap: () => ref
                          .read(appSettingsProvider.notifier)
                          .setTerminalScheme(item),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 112,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: p.panel,
                          borderRadius: BorderRadius.circular(
                            EizhuTokens.radiusLg,
                          ),
                          border: Border.all(
                            color: selected ? p.accent : p.borderSubtle,
                            width: selected ? 1.6 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 36,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: preview.background,
                                borderRadius: BorderRadius.circular(
                                  EizhuTokens.radiusSm,
                                ),
                                border: Border.all(color: p.edgeSoft),
                              ),
                              child: Row(
                                children: [
                                  _SwatchDot(preview.red),
                                  const SizedBox(width: 5),
                                  _SwatchDot(preview.green),
                                  const SizedBox(width: 5),
                                  _SwatchDot(preview.blue),
                                  const SizedBox(width: 5),
                                  _SwatchDot(preview.yellow),
                                  const Spacer(),
                                  Text(
                                    'Aa',
                                    style: TextStyle(
                                      fontFamily: EizhuTokens.mono,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: preview.foreground,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      color: selected ? p.fg : p.fg3,
                                    ),
                                  ),
                                ),
                                if (selected)
                                  Icon(
                                    LucideIcons.check,
                                    size: 13,
                                    color: p.accent,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (scheme == TerminalColorSchemeId.eizhu) ...[
                const SizedBox(height: EizhuTokens.spaceMd),
                const EzSectionHeader('画布明暗'),
                EzPanel(
                  radius: EizhuTokens.radiusXl,
                  padding: const EdgeInsets.all(EizhuTokens.spaceSm),
                  child: Row(
                    children: [
                      for (final option in TerminalThemePreference.values) ...[
                        Expanded(
                          child: _ThemeOptionChip(
                            label: option.label,
                            selected: termPref == option,
                            onTap: () => ref
                                .read(appSettingsProvider.notifier)
                                .setTerminalTheme(option),
                          ),
                        ),
                        if (option != TerminalThemePreference.values.last)
                          const SizedBox(width: EizhuTokens.spaceXs),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: EizhuTokens.spaceMd),
              const EzSectionHeader('字体与连接'),
              EzPanel(
                radius: EizhuTokens.radiusXl,
                padding: const EdgeInsets.symmetric(
                  horizontal: EizhuTokens.spaceMd,
                ),
                child: Column(
                  children: [
                    SettingsFieldRow(
                      title: '字体大小',
                      desc: '调整终端显示字号，当前会话即时生效',
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: '减小字号',
                            visualDensity: VisualDensity.compact,
                            onPressed: sizeIdx > 0
                                ? () => ref
                                      .read(appSettingsProvider.notifier)
                                      .setTerminalFontSize(
                                        kTerminalFontSizeChoices[sizeIdx - 1],
                                      )
                                : null,
                            icon: const Icon(LucideIcons.minus, size: 16),
                          ),
                          SizedBox(
                            width: 40,
                            child: Text(
                              _fmtSize(size),
                              textAlign: TextAlign.center,
                              style: EizhuTheme.mono(
                                context,
                                size: 13.5,
                                weight: FontWeight.w600,
                                color: p.fg,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: '增大字号',
                            visualDensity: VisualDensity.compact,
                            onPressed:
                                sizeIdx >= 0 &&
                                    sizeIdx <
                                        kTerminalFontSizeChoices.length - 1
                                ? () => ref
                                      .read(appSettingsProvider.notifier)
                                      .setTerminalFontSize(
                                        kTerminalFontSizeChoices[sizeIdx + 1],
                                      )
                                : null,
                            icon: const Icon(LucideIcons.plus, size: 16),
                          ),
                        ],
                      ),
                      onTap: () => _pickSize(context, ref),
                    ),
                    const Divider(),
                    SettingsFieldRow(
                      title: '切回前台自动重连',
                      desc: '应用从后台恢复时若连接已断开，自动重新建立会话',
                      trailing: Switch(
                        value: settings.autoReconnect,
                        onChanged: (value) => ref
                            .read(appSettingsProvider.notifier)
                            .setAutoReconnect(value),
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

  void _pickSize(BuildContext context, WidgetRef ref) {
    final current = ref.read(appSettingsProvider).terminalFontSize;
    final p = EizhuPalette.of(context);
    ezShowSheet<void>(
      context: context,
      title: '字体大小',
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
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
      ),
    );
  }
}

class _SwatchDot extends StatelessWidget {
  const _SwatchDot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 7,
    height: 7,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _ThemeOptionChip extends StatelessWidget {
  const _ThemeOptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: selected ? cs.primary : p.elevated,
      borderRadius: BorderRadius.circular(EizhuTokens.radiusMd),
      child: InkWell(
        borderRadius: BorderRadius.circular(EizhuTokens.radiusMd),
        onTap: onTap,
        child: Container(
          height: 38,
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? cs.onPrimary : p.fg2,
            ),
          ),
        ),
      ),
    );
  }
}

String _fmtSize(double size) =>
    size == size.roundToDouble() ? '${size.toInt()}' : '$size';

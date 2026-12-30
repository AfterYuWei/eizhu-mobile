import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/settings/app_l10n.dart';
import '../../core/settings/app_settings.dart';
import '../../core/ui/widgets.dart';

/// 外观二级页：三张迷你主题预览卡（跟随系统/浅色/深色），
/// 点选即时全局生效并持久化——不再走底部弹层。
class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final l10n = AppL10n.of(context, settings.language);
    final p = EizhuPalette.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(l10n.t('外观', 'Appearance'))),
      body: Builder(
        builder: (context) => EzEdgeFade(
          child: ListView(
            padding: ezFadeScrollPadding(context),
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
                      l10n.t('主题', 'Theme'),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: p.fg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.t('选择界面配色方案，点卡片即时生效', 'Choose interface theme'),
                      style: TextStyle(fontSize: 12.5, color: p.fg4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EizhuTokens.spaceSm),
              Row(
                children: [
                  for (final mode in ThemeMode.values) ...[
                    Expanded(
                      child: _ThemeCard(
                        mode: mode,
                        selected: settings.themeMode == mode,
                        onTap: () => ref
                            .read(appSettingsProvider.notifier)
                            .setThemeMode(mode),
                      ),
                    ),
                    if (mode != ThemeMode.values.last)
                      const SizedBox(width: EizhuTokens.spaceSm),
                  ],
                ],
              ),
              const SizedBox(height: EizhuTokens.spaceLg),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: EizhuTokens.spaceXs,
                  vertical: EizhuTokens.spaceXs,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('语言', 'Language'),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: p.fg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.t(
                        '切换界面显示语言（中文 / English）',
                        'Switch display language',
                      ),
                      style: TextStyle(fontSize: 12.5, color: p.fg4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EizhuTokens.spaceXs),
              EzPanel(
                radius: EizhuTokens.radiusXl,
                padding: const EdgeInsets.all(EizhuTokens.spaceSm),
                child: Row(
                  children: [
                    for (final lang in AppLanguage.values) ...[
                      Expanded(
                        child: Material(
                          color: settings.language == lang
                              ? Theme.of(context).colorScheme.primary
                              : p.elevated,
                          borderRadius: BorderRadius.circular(
                            EizhuTokens.radiusMd,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              EizhuTokens.radiusMd,
                            ),
                            onTap: () => ref
                                .read(appSettingsProvider.notifier)
                                .setLanguage(lang),
                            child: Container(
                              height: 38,
                              alignment: Alignment.center,
                              child: Text(
                                l10n.isEn ? lang.enLabel : lang.zhLabel,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: settings.language == lang
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: settings.language == lang
                                      ? Theme.of(context).colorScheme.onPrimary
                                      : p.fg2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (lang != AppLanguage.values.last)
                        const SizedBox(width: EizhuTokens.spaceXs),
                    ],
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

/// 单张主题预览卡：迷你界面 mock + 标签；选中描 accent 边（呼应输入框聚焦）。
class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final ThemeMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final radius = BorderRadius.circular(EizhuTokens.radiusMd);
    final label = AppSettings.themeModeLabelOf(mode);

    return InkWell(
      borderRadius: radius,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: selected ? p.accent : p.edgeSoft,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 预览区：mock 颜色固定取对应调色板常量，不随当前主题变。
            ClipRRect(
              // 内层裁剪比卡片边框半径小一档，避免露出直角。
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(EizhuTokens.radiusSm),
              ),
              child: SizedBox(
                height: 84,
                child: switch (mode) {
                  ThemeMode.light => _mockScreen(EizhuPalette.light),
                  ThemeMode.dark => _mockScreen(EizhuPalette.dark),
                  ThemeMode.system => Row(
                    children: [
                      Expanded(child: _mockScreen(EizhuPalette.light)),
                      Expanded(child: _mockScreen(EizhuPalette.dark)),
                    ],
                  ),
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    Icon(LucideIcons.check, size: 13, color: p.accent),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected ? p.fg : p.fg4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 迷你界面 mock：页面底 + 一张小面板（标题条 + 两行灰条）。
  static Widget _mockScreen(EizhuPalette m) {
    return Container(
      color: m.surfaceApp,
      padding: const EdgeInsets.all(6),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: m.panel,
          borderRadius: BorderRadius.circular(EizhuTokens.radiusXs),
          border: Border.all(color: m.edgeSoft),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _bar(0.55, m.fg2),
            const SizedBox(height: 5),
            _bar(0.9, m.fg5),
            const SizedBox(height: 4),
            _bar(0.72, m.fg5),
          ],
        ),
      ),
    );
  }

  static Widget _bar(double widthFactor, Color color) => Align(
    alignment: Alignment.centerLeft,
    child: FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: 4,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    ),
  );
}

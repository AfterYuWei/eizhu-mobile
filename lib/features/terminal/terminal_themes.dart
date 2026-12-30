import 'package:flutter/material.dart';
import 'package:xterm/ui.dart';

import '../../core/settings/app_settings.dart';

/// 终端内置配色方案。
enum TerminalColorSchemeId {
  eizhu('Eizhu 默认', null),
  catppuccinMocha('Catppuccin', true),
  tokyoNight('Tokyo Night', true),
  dracula('Dracula', true),
  nord('Nord', true),
  solarizedDark('Solarized Dark', true),
  solarizedLight('Solarized Light', false);

  const TerminalColorSchemeId(this.label, this.fixedDark);

  final String label;

  /// 若非 null，表示该方案固定为深色或浅色；为 null 时遵循 [TerminalThemePreference]。
  final bool? fixedDark;
}

const terminalThemeDark = TerminalTheme(
  cursor: Color(0xFFEDEDED),
  selection: Color(0x4D0070F3),
  foreground: Color(0xFFEDEDED),
  background: Color(0xFF0A0A0A),
  black: Color(0xFF17171A),
  red: Color(0xFFEE0000),
  green: Color(0xFF16A34A),
  yellow: Color(0xFFF5A623),
  blue: Color(0xFF0070F3),
  magenta: Color(0xFFEB367F),
  cyan: Color(0xFF50E3C2),
  white: Color(0xFFEAEAEA),
  brightBlack: Color(0xFF8F8F8F),
  brightRed: Color(0xFFFF6B6B),
  brightGreen: Color(0xFF4ADE80),
  brightYellow: Color(0xFFFFC66D),
  brightBlue: Color(0xFF3291FF),
  brightMagenta: Color(0xFFFF66B8),
  brightCyan: Color(0xFF8CFFE8),
  brightWhite: Color(0xFFFFFFFF),
  searchHitBackground: Color(0x29F5A623),
  searchHitBackgroundCurrent: Color(0x66F5A623),
  searchHitForeground: Color(0xFF0A0A0A),
);

const terminalThemeLight = TerminalTheme(
  cursor: Color(0xFF0A0A0A),
  selection: Color(0x4D0070F3),
  foreground: Color(0xFF171717),
  background: Color(0xFFF8F8F9),
  black: Color(0xFF17171A),
  red: Color(0xFFC50000),
  green: Color(0xFF16A34A),
  yellow: Color(0xFFAB570A),
  blue: Color(0xFF0070F3),
  magenta: Color(0xFFEB367F),
  cyan: Color(0xFF0E7490),
  white: Color(0xFFEAEAEA),
  brightBlack: Color(0xFF8F8F8F),
  brightRed: Color(0xFFEE0000),
  brightGreen: Color(0xFF16A34A),
  brightYellow: Color(0xFFAB570A),
  brightBlue: Color(0xFF0761D1),
  brightMagenta: Color(0xFFEB367F),
  brightCyan: Color(0xFF0891B2),
  brightWhite: Color(0xFFFFFFFF),
  searchHitBackground: Color(0x29F5A623),
  searchHitBackgroundCurrent: Color(0x66F5A623),
  searchHitForeground: Color(0xFF0A0A0A),
);

const _catppuccinMocha = TerminalTheme(
  cursor: Color(0xFFF5E0DC),
  selection: Color(0x4D89B4FA),
  foreground: Color(0xFFCDD6F4),
  background: Color(0xFF1E1E2E),
  black: Color(0xFF45475A),
  red: Color(0xFFF38BA8),
  green: Color(0xFFA6E3A1),
  yellow: Color(0xFFF9E2AF),
  blue: Color(0xFF89B4FA),
  magenta: Color(0xFFF5C2E7),
  cyan: Color(0xFF94E2D5),
  white: Color(0xFFBAC2DE),
  brightBlack: Color(0xFF585B70),
  brightRed: Color(0xFFF38BA8),
  brightGreen: Color(0xFFA6E3A1),
  brightYellow: Color(0xFFF9E2AF),
  brightBlue: Color(0xFF89B4FA),
  brightMagenta: Color(0xFFF5C2E7),
  brightCyan: Color(0xFF94E2D5),
  brightWhite: Color(0xFFA6ADC8),
  searchHitBackground: Color(0x40F9E2AF),
  searchHitBackgroundCurrent: Color(0x80F9E2AF),
  searchHitForeground: Color(0xFF1E1E2E),
);

const _tokyoNight = TerminalTheme(
  cursor: Color(0xFFC0CAF5),
  selection: Color(0x4D7AA2F7),
  foreground: Color(0xFFC0CAF5),
  background: Color(0xFF1A1B26),
  black: Color(0xFF15161E),
  red: Color(0xFFF7768E),
  green: Color(0xFF9ECE6A),
  yellow: Color(0xFFE0AF68),
  blue: Color(0xFF7AA2F7),
  magenta: Color(0xFFBB9AF7),
  cyan: Color(0xFF7DCFFF),
  white: Color(0xFFA9B1D6),
  brightBlack: Color(0xFF414868),
  brightRed: Color(0xFFF7768E),
  brightGreen: Color(0xFF9ECE6A),
  brightYellow: Color(0xFFE0AF68),
  brightBlue: Color(0xFF7AA2F7),
  brightMagenta: Color(0xFFBB9AF7),
  brightCyan: Color(0xFF7DCFFF),
  brightWhite: Color(0xFFC0CAF5),
  searchHitBackground: Color(0x40E0AF68),
  searchHitBackgroundCurrent: Color(0x80E0AF68),
  searchHitForeground: Color(0xFF1A1B26),
);

const _dracula = TerminalTheme(
  cursor: Color(0xFFF8F8F2),
  selection: Color(0x4DBD93F9),
  foreground: Color(0xFFF8F8F2),
  background: Color(0xFF282A36),
  black: Color(0xFF21222C),
  red: Color(0xFFFF5555),
  green: Color(0xFF50FA7B),
  yellow: Color(0xFFF1FA8C),
  blue: Color(0xFFBD93F9),
  magenta: Color(0xFFFF79C6),
  cyan: Color(0xFF8BE9FD),
  white: Color(0xFFF8F8F2),
  brightBlack: Color(0xFF6272A4),
  brightRed: Color(0xFFFF6E6E),
  brightGreen: Color(0xFF69FF94),
  brightYellow: Color(0xFFFFFFA5),
  brightBlue: Color(0xFFD6ACFF),
  brightMagenta: Color(0xFFFF92DF),
  brightCyan: Color(0xFFA4FFFF),
  brightWhite: Color(0xFFFFFFFF),
  searchHitBackground: Color(0x40F1FA8C),
  searchHitBackgroundCurrent: Color(0x80F1FA8C),
  searchHitForeground: Color(0xFF282A36),
);

const _nord = TerminalTheme(
  cursor: Color(0xFFD8DEE9),
  selection: Color(0x4D88C0D0),
  foreground: Color(0xFFD8DEE9),
  background: Color(0xFF2E3440),
  black: Color(0xFF3B4252),
  red: Color(0xFFBF616A),
  green: Color(0xFFA3BE8C),
  yellow: Color(0xFFEBCB8B),
  blue: Color(0xFF81A1C1),
  magenta: Color(0xFFB48EAD),
  cyan: Color(0xFF88C0D0),
  white: Color(0xFFE5E9F0),
  brightBlack: Color(0xFF4C566A),
  brightRed: Color(0xFFBF616A),
  brightGreen: Color(0xFFA3BE8C),
  brightYellow: Color(0xFFEBCB8B),
  brightBlue: Color(0xFF81A1C1),
  brightMagenta: Color(0xFFB48EAD),
  brightCyan: Color(0xFF8FBCBB),
  brightWhite: Color(0xFFECEFF4),
  searchHitBackground: Color(0x40EBCB8B),
  searchHitBackgroundCurrent: Color(0x80EBCB8B),
  searchHitForeground: Color(0xFF2E3440),
);

const _solarizedDark = TerminalTheme(
  cursor: Color(0xFF93A1A1),
  selection: Color(0x4D268BD2),
  foreground: Color(0xFF839496),
  background: Color(0xFF002B36),
  black: Color(0xFF073642),
  red: Color(0xFFDC322F),
  green: Color(0xFF859900),
  yellow: Color(0xFFB58900),
  blue: Color(0xFF268BD2),
  magenta: Color(0xFFD33682),
  cyan: Color(0xFF2AA198),
  white: Color(0xFFEEE8D5),
  brightBlack: Color(0xFF586E75),
  brightRed: Color(0xFFCB4B16),
  brightGreen: Color(0xFF859900),
  brightYellow: Color(0xFFB58900),
  brightBlue: Color(0xFF268BD2),
  brightMagenta: Color(0xFF6C71C4),
  brightCyan: Color(0xFF2AA198),
  brightWhite: Color(0xFFFDF6E3),
  searchHitBackground: Color(0x40B58900),
  searchHitBackgroundCurrent: Color(0x80B58900),
  searchHitForeground: Color(0xFF002B36),
);

const _solarizedLight = TerminalTheme(
  cursor: Color(0xFF657B83),
  selection: Color(0x4D268BD2),
  foreground: Color(0xFF657B83),
  background: Color(0xFFFDF6E3),
  black: Color(0xFF073642),
  red: Color(0xFFDC322F),
  green: Color(0xFF859900),
  yellow: Color(0xFFB58900),
  blue: Color(0xFF268BD2),
  magenta: Color(0xFFD33682),
  cyan: Color(0xFF2AA198),
  white: Color(0xFFEEE8D5),
  brightBlack: Color(0xFF839496),
  brightRed: Color(0xFFCB4B16),
  brightGreen: Color(0xFF586E75),
  brightYellow: Color(0xFF657B83),
  brightBlue: Color(0xFF268BD2),
  brightMagenta: Color(0xFF6C71C4),
  brightCyan: Color(0xFF2AA198),
  brightWhite: Color(0xFF002B36),
  searchHitBackground: Color(0x40B58900),
  searchHitBackgroundCurrent: Color(0x80B58900),
  searchHitForeground: Color(0xFFFDF6E3),
);

/// 根据所选配色方案与画布明暗偏好解析最终 [TerminalTheme] 及明暗标志。
({TerminalTheme theme, bool isDark}) resolveTerminalTheme(
  BuildContext context, {
  required TerminalColorSchemeId scheme,
  required TerminalThemePreference preference,
}) {
  return switch (scheme) {
    TerminalColorSchemeId.catppuccinMocha => (
      theme: _catppuccinMocha,
      isDark: true,
    ),
    TerminalColorSchemeId.tokyoNight => (theme: _tokyoNight, isDark: true),
    TerminalColorSchemeId.dracula => (theme: _dracula, isDark: true),
    TerminalColorSchemeId.nord => (theme: _nord, isDark: true),
    TerminalColorSchemeId.solarizedDark => (
      theme: _solarizedDark,
      isDark: true,
    ),
    TerminalColorSchemeId.solarizedLight => (
      theme: _solarizedLight,
      isDark: false,
    ),
    TerminalColorSchemeId.eizhu => (() {
      final isDark = switch (preference) {
        TerminalThemePreference.dark => true,
        TerminalThemePreference.light => false,
        TerminalThemePreference.system =>
          Theme.of(context).brightness == Brightness.dark,
      };
      return (
        theme: isDark ? terminalThemeDark : terminalThemeLight,
        isDark: isDark,
      );
    })(),
  };
}

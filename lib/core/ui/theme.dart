import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

/// 从桌面端令牌组装的 Material 3 主题。
///
/// 核心约定（与桌面端一致）：主按钮为墨色实心，蓝色 #0070f3 只做
/// 链接/选中/活动强调；灰填充输入框 + 6px 圆角；发丝边分组面板。
abstract final class EizhuTheme {
  static ThemeData light() => _build(EizhuPalette.light, Brightness.light);

  static ThemeData dark() => _build(EizhuPalette.dark, Brightness.dark);

  /// 等宽文字（主机地址 / 端口 / 命令），对应桌面 --mono 的使用场景。
  static TextStyle mono(
    BuildContext context, {
    double? size,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
  }) {
    final p = EizhuPalette.of(context);
    return TextStyle(
      fontFamily: EizhuTokens.mono,
      fontSize: size ?? 13,
      fontWeight: weight,
      color: color ?? p.fg2,
      height: height,
    );
  }

  static ThemeData _build(EizhuPalette p, Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    final ColorScheme scheme = ColorScheme(
      brightness: brightness,
      // 墨色主按钮：浅色 #0a0a0a 底白字，深色反转为浅字深底（桌面 --fg/overlay）。
      primary: isDark ? p.fg : p.fg,
      onPrimary: isDark ? const Color(0xFF141519) : const Color(0xFFFFFFFF),
      primaryContainer: isDark ? p.fg : p.fg2,
      onPrimaryContainer: isDark ? const Color(0xFF141519) : const Color(0xFFFFFFFF),
      secondary: p.fg3,
      onSecondary: isDark ? const Color(0xFF141519) : const Color(0xFFFFFFFF),
      secondaryContainer: p.active,
      onSecondaryContainer: p.fg,
      tertiary: isDark ? p.accentHi : p.accent,
      onTertiary: isDark ? const Color(0xFF0A0A0A) : const Color(0xFFFFFFFF),
      tertiaryContainer: p.accentBg,
      onTertiaryContainer: isDark ? p.accentHi : p.accentHi,
      error: p.red,
      onError: isDark ? const Color(0xFF0A0A0A) : const Color(0xFFFFFFFF),
      errorContainer: p.redBg,
      onErrorContainer: isDark ? p.red : p.redDeep,
      surface: p.surfaceApp,
      onSurface: p.fg,
      onSurfaceVariant: isDark ? p.fg2 : p.fg3,
      surfaceContainerLowest: isDark ? p.inputFill : p.panel,
      surfaceContainerLow: p.panel,
      surfaceContainer: p.chrome,
      surfaceContainerHigh: p.elevated,
      surfaceContainerHighest: p.active,
      outline: p.border,
      outlineVariant: p.borderSubtle,
      inverseSurface: p.fg,
      onInverseSurface: isDark ? const Color(0xFF0A0A0A) : const Color(0xFFFAFAFA),
      inversePrimary: isDark ? p.accent : p.accentHi,
      shadow: const Color(0xFF000000),
      scrim: const Color(0xFF121418),
      surfaceTint: const Color(0x00000000),
    );

    final ColorScheme cs = scheme;
    final TextTheme text = _textTheme(p);

    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: cs.surface,
      splashFactory: InkRipple.splashFactory,
      textTheme: text,
      iconTheme: IconThemeData(color: p.fg3, size: EizhuTokens.iconSize),
      primaryIconTheme: IconThemeData(color: cs.onPrimary, size: EizhuTokens.iconSize),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: cs.tertiary,
        selectionColor: isDark ? const Color(0x423291FF) : const Color(0x2E0070F3),
        selectionHandleColor: cs.tertiary,
      ),
      appBarTheme: AppBarTheme(
        // 标题直接落在页面底色上，不再单独铺一层 chrome 白条。
        backgroundColor: Colors.transparent,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        // 与客户端一致： chrome 与页面底色分层即可，不加细线分割。
        titleTextStyle: text.titleLarge,
        toolbarTextStyle: text.bodyMedium,
        systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStatePropertyAll(cs.primary),
          foregroundColor: WidgetStatePropertyAll(cs.onPrimary),
          minimumSize: const WidgetStatePropertyAll(Size(0, EizhuTokens.buttonHeight)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: EizhuTokens.spaceLg),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(EizhuTokens.radiusMd)),
          ),
          elevation: const WidgetStatePropertyAll(0),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.1),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(p.fg2),
          backgroundColor: WidgetStatePropertyAll(p.panel),
          minimumSize: const WidgetStatePropertyAll(Size(0, EizhuTokens.buttonHeight)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: EizhuTokens.spaceLg),
          ),
          side: WidgetStatePropertyAll(BorderSide(color: p.border)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(EizhuTokens.radiusMd)),
          ),
          elevation: const WidgetStatePropertyAll(0),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.1),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(cs.tertiary),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.inputFill,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: EizhuTokens.spaceSm + 2,
          vertical: 13,
        ),
        hintStyle: TextStyle(fontSize: 14, color: p.fg4),
        errorStyle: TextStyle(fontSize: 12, color: p.redDeep),
        border: _inputBorder(p.border),
        enabledBorder: _inputBorder(p.border),
        focusedBorder: _inputBorder(cs.tertiary, width: 1.4),
        errorBorder: _inputBorder(p.red),
        focusedErrorBorder: _inputBorder(p.red, width: 1.4),
        prefixIconColor: p.fg4,
        suffixIconColor: p.fg4,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.panel,
        selectedColor: p.fg,
        checkmarkColor: cs.onPrimary,
        side: BorderSide(color: p.edgePanelStrong),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        labelPadding: EdgeInsets.zero,
        labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: p.fg3),
        secondaryLabelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: cs.onPrimary,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: p.chrome,
        surfaceTintColor: const Color(0x00000000),
        indicatorColor: p.accentBg,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final color = states.contains(WidgetState.selected) ? p.fg : p.fg4;
          return TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: color);
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final color = states.contains(WidgetState.selected) ? cs.tertiary : p.fg3;
          return IconThemeData(color: color, size: EizhuTokens.iconSize + 2);
        }),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.fg3,
        titleTextStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: p.fg),
        subtitleTextStyle: TextStyle(fontSize: 13, color: p.fg3),
      ),
      dividerTheme: DividerThemeData(color: p.borderSubtle, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: p.overlay,
        surfaceTintColor: const Color(0x00000000),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(EizhuTokens.radiusXl)),
        titleTextStyle: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: p.fg,
          height: 1.4,
        ),
        contentTextStyle: TextStyle(fontSize: 14, color: p.fg3, height: 1.5),
        barrierColor: p.dialogOverlay,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.overlay,
        surfaceTintColor: const Color(0x00000000),
        modalBarrierColor: p.dialogOverlay,
        showDragHandle: true,
        dragHandleColor: p.fg5,
        dragHandleSize: const Size(36, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(EizhuTokens.radiusXl)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.fg,
        contentTextStyle: TextStyle(fontSize: 13.5, color: isDark ? p.fg : p.panel),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(EizhuTokens.radiusMd)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: const StadiumBorder(),
        extendedTextStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        extendedPadding: const EdgeInsets.symmetric(horizontal: 20),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStatePropertyAll(isDark ? p.panel : p.panel),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? cs.tertiary : p.hover,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const Color(0x00000000)
              : p.borderSubtle,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        side: BorderSide(color: p.border),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? cs.tertiary : const Color(0x00000000),
        ),
        checkColor: const WidgetStatePropertyAll(Color(0xFFFFFFFF)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(EizhuTokens.radiusXs)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.overlay,
        surfaceTintColor: const Color(0x00000000),
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EizhuTokens.radiusLg),
          side: BorderSide(color: p.edgePanelStrong),
        ),
        textStyle: TextStyle(fontSize: 13.5, color: p.fg2),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: cs.tertiary,
        linearTrackColor: p.edgeSoft,
        circularTrackColor: p.edgeSoft,
      ),
      extensions: <ThemeExtension<dynamic>>[
        EizhuExt(
          accentBg: p.accentBg,
          linkSoft: p.linkSoft,
          green: p.green,
          greenBg: p.greenBg,
          red: p.red,
          redDeep: p.redDeep,
          redBg: p.redBg,
          yellow: p.yellow,
          yellowSoft: p.yellowSoft,
          yellowDeep: p.yellowDeep,
          yellowBg: p.yellowBg,
          violet: p.violet,
          violetSoft: p.violetSoft,
          edgeSoft: p.edgeSoft,
          edgePanelStrong: p.edgePanelStrong,
        ),
      ],
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(EizhuTokens.radiusSm),
        borderSide: BorderSide(color: color, width: width),
      );

  static TextTheme _textTheme(EizhuPalette p) {
    const String family = EizhuTokens.sans;
    return TextTheme(
      displaySmall: TextStyle(
          fontFamily: family,
          fontSize: 28,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.6,
          color: p.fg,
          height: 1.2),
      headlineSmall: TextStyle(
          fontFamily: family,
          fontSize: 22,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.4,
          color: p.fg,
          height: 1.25),
      titleLarge: TextStyle(
          fontFamily: family,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: p.fg,
          height: 1.3),
      titleMedium: TextStyle(
          fontFamily: family,
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: p.fg,
          height: 1.3),
      titleSmall: TextStyle(
          fontFamily: family,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: p.fg,
          height: 1.3),
      bodyLarge: TextStyle(
          fontFamily: family, fontSize: 15, color: p.fg2, height: 1.45),
      bodyMedium: TextStyle(
          fontFamily: family, fontSize: 14, color: p.fg2, height: 1.45),
      bodySmall: TextStyle(
          fontFamily: family, fontSize: 12.5, color: p.fg3, height: 1.5),
      labelLarge: TextStyle(
          fontFamily: family, fontSize: 14, fontWeight: FontWeight.w500, color: p.fg),
      labelMedium: TextStyle(
          fontFamily: family, fontSize: 12, fontWeight: FontWeight.w500, color: p.fg3),
      labelSmall: TextStyle(
          fontFamily: family,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
          color: p.fg4),
    );
  }
}

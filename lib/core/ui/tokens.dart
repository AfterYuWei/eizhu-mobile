import 'package:flutter/material.dart';

/// 设计令牌：与桌面端 XControl（apps/web/src/index.css，Geist/Vercel 风格）逐值对齐。
///
/// 桌面 12px 基准在移动端整体放大一号：控件高度 44、正文 14、行高 60。
abstract final class EizhuTokens {
  // ── 圆角（--r-xs/sm/r/lg/xl/pill）──
  static const double radiusXs = 4;
  static const double radiusSm = 6;
  static const double radiusMd = 8;
  static const double radiusLg = 12;
  static const double radiusXl = 16;
  static const double radiusPill = 100;

  // ── 间距（spacing.xxs–xl）──
  static const double spaceXxs = 4;
  static const double spaceXs = 8;
  static const double spaceSm = 12;
  static const double spaceMd = 16;
  static const double spaceLg = 24;
  static const double spaceXl = 32;

  // ── 控件尺寸（移动端放大档）──
  static const double buttonHeight = 44;
  static const double inputHeight = 44;
  static const double rowHeight = 60;
  static const double iconBox = 36;
  static const double iconSize = 18;
  static const double statusDot = 6;

  // ── 页面横向留白 ──
  static const EdgeInsets pageH = EdgeInsets.symmetric(horizontal: spaceMd);

  // ── 字体 ──
  static const String sans = 'Inter';
  static const String mono = 'JetBrainsMono';
}

/// 浅色/深色调色板（index.css :root/.light 与 .dark 两套令牌）。
class EizhuPalette {
  const EizhuPalette({
    required this.surfaceApp,
    required this.chrome,
    required this.panel,
    required this.overlay,
    required this.elevated,
    required this.hover,
    required this.active,
    required this.inputFill,
    required this.border,
    required this.borderSubtle,
    required this.edgeSoft,
    required this.edgePanelStrong,
    required this.fg,
    required this.fg2,
    required this.fg3,
    required this.fg4,
    required this.fg5,
    required this.accent,
    required this.accentHi,
    required this.accentBg,
    required this.linkSoft,
    required this.green,
    required this.greenBg,
    required this.red,
    required this.redDeep,
    required this.redBg,
    required this.yellow,
    required this.yellowSoft,
    required this.yellowDeep,
    required this.yellowBg,
    required this.violet,
    required this.violetSoft,
    required this.cyan,
    required this.magenta,
    required this.dialogOverlay,
  });

  // 表面阶梯（--surface-app/chrome/panel/overlay）
  final Color surfaceApp;
  final Color chrome;
  final Color panel;
  final Color overlay;

  // 交互底色阶梯（--bg-elevated/hover/active/input）
  final Color elevated;
  final Color hover;
  final Color active;
  final Color inputFill;

  // 边框（--border、--border-subtle、--edge-soft、--edge-panel-strong）
  final Color border;
  final Color borderSubtle;
  final Color edgeSoft;
  final Color edgePanelStrong;

  // 文字阶梯（--fg…--fg-5）
  final Color fg;
  final Color fg2;
  final Color fg3;
  final Color fg4;
  final Color fg5;

  // 强调（--accent/-hi/-bg、--link-soft）
  final Color accent;
  final Color accentHi;
  final Color accentBg;
  final Color linkSoft;

  // 语义色三件套（纯色 / 12% 透明底 / deep 档）
  final Color green;
  final Color greenBg;
  final Color red;
  final Color redDeep;
  final Color redBg;
  final Color yellow;
  final Color yellowSoft;
  final Color yellowDeep;
  final Color yellowBg;
  final Color violet;
  final Color violetSoft;
  final Color cyan;
  final Color magenta;
  final Color dialogOverlay;

  static const EizhuPalette light = EizhuPalette(
    surfaceApp: Color(0xFFF4F5F6),
    chrome: Color(0xFFF8F8F9),
    panel: Color(0xFFFFFFFF),
    overlay: Color(0xFFFFFFFF),
    elevated: Color(0xFFF2F2F2),
    hover: Color(0xFFEAEAEA),
    active: Color(0xFFEAEAEA),
    inputFill: Color(0xFFF2F2F2),
    border: Color(0xFFD9D9DC),
    borderSubtle: Color(0xFFE7E7E9),
    edgeSoft: Color(0x1314181F), // rgba(20,24,31,0.075)
    edgePanelStrong: Color(0x3014181F), // rgba(20,24,31,0.19)
    fg: Color(0xFF0A0A0A),
    fg2: Color(0xFF171717),
    fg3: Color(0xFF4D4D4D),
    fg4: Color(0xFF8F8F8F),
    fg5: Color(0xFFA1A1A1),
    accent: Color(0xFF0070F3),
    accentHi: Color(0xFF0761D1),
    accentBg: Color(0x140070F3), // rgba(0,112,243,0.08)
    linkSoft: Color(0xFFD3E5FF),
    green: Color(0xFF16A34A),
    greenBg: Color(0x1A16A34A), // rgba(22,163,74,0.10)
    red: Color(0xFFEE0000),
    redDeep: Color(0xFFC50000),
    redBg: Color(0x14EE0000), // rgba(238,0,0,0.08)
    yellow: Color(0xFFF5A623),
    yellowSoft: Color(0xFFFFEFCF),
    yellowDeep: Color(0xFFAB570A),
    yellowBg: Color(0x1AF5A623), // rgba(245,166,35,0.10)
    violet: Color(0xFF7928CA),
    violetSoft: Color(0xFFD8CCF1),
    cyan: Color(0xFF50E3C2),
    magenta: Color(0xFFEB367F),
    dialogOverlay: Color(0x61121418), // rgba(18,20,24,0.38)
  );

  static const EizhuPalette dark = EizhuPalette(
    surfaceApp: Color(0xFF08090B),
    chrome: Color(0xFF111216),
    panel: Color(0xFF111216),
    overlay: Color(0xFF141519),
    elevated: Color(0xFF151518),
    hover: Color(0xFF18181C),
    active: Color(0xFF202126),
    inputFill: Color(0xFF0C0C0F),
    border: Color(0xFF34353C),
    borderSubtle: Color(0xFF26272D),
    edgeSoft: Color(0x0FFFFFFF), // rgba(255,255,255,0.058)
    edgePanelStrong: Color(0x25FFFFFF), // rgba(255,255,255,0.145)
    fg: Color(0xFFEDEDED),
    fg2: Color(0xFFA3A3A3),
    fg3: Color(0xFF737373),
    fg4: Color(0xFF525252),
    fg5: Color(0xFF333333),
    accent: Color(0xFF0070F3),
    accentHi: Color(0xFF3291FF),
    accentBg: Color(0x1F0070F3), // rgba(0,112,243,0.12)
    linkSoft: Color(0x293291FF), // rgba(50,145,255,0.16)
    green: Color(0xFF22C55E),
    greenBg: Color(0x1F22C55E), // rgba(34,197,94,0.12)
    red: Color(0xFFEF4444),
    redDeep: Color(0xFFC50000),
    redBg: Color(0x1FEF4444), // rgba(239,68,68,0.12)
    yellow: Color(0xFFF5A623),
    yellowSoft: Color(0x29F5A623), // rgba(245,166,35,0.16)
    yellowDeep: Color(0xFFAB570A),
    yellowBg: Color(0x1FF5A623), // rgba(245,166,35,0.12)
    violet: Color(0xFF7928CA),
    violetSoft: Color(0x337928CA), // rgba(121,40,202,0.20)
    cyan: Color(0xFF50E3C2),
    magenta: Color(0xFFEB367F),
    dialogOverlay: Color(0x94000000), // rgba(0,0,0,0.58)
  );

  /// 按当前亮度取对应调色板。
  static EizhuPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// ColorScheme 装不下的补充令牌（语义色、edge 阶梯），随主题注入。
@immutable
class EizhuExt extends ThemeExtension<EizhuExt> {
  const EizhuExt({
    required this.accentBg,
    required this.linkSoft,
    required this.green,
    required this.greenBg,
    required this.red,
    required this.redDeep,
    required this.redBg,
    required this.yellow,
    required this.yellowSoft,
    required this.yellowDeep,
    required this.yellowBg,
    required this.violet,
    required this.violetSoft,
    required this.edgeSoft,
    required this.edgePanelStrong,
  });

  final Color accentBg;
  final Color linkSoft;
  final Color green;
  final Color greenBg;
  final Color red;
  final Color redDeep;
  final Color redBg;
  final Color yellow;
  final Color yellowSoft;
  final Color yellowDeep;
  final Color yellowBg;
  final Color violet;
  final Color violetSoft;
  final Color edgeSoft;
  final Color edgePanelStrong;

  static EizhuExt of(BuildContext context) =>
      Theme.of(context).extension<EizhuExt>()!;

  @override
  EizhuExt copyWith({
    Color? accentBg,
    Color? linkSoft,
    Color? green,
    Color? greenBg,
    Color? red,
    Color? redDeep,
    Color? redBg,
    Color? yellow,
    Color? yellowSoft,
    Color? yellowDeep,
    Color? yellowBg,
    Color? violet,
    Color? violetSoft,
    Color? edgeSoft,
    Color? edgePanelStrong,
  }) {
    return EizhuExt(
      accentBg: accentBg ?? this.accentBg,
      linkSoft: linkSoft ?? this.linkSoft,
      green: green ?? this.green,
      greenBg: greenBg ?? this.greenBg,
      red: red ?? this.red,
      redDeep: redDeep ?? this.redDeep,
      redBg: redBg ?? this.redBg,
      yellow: yellow ?? this.yellow,
      yellowSoft: yellowSoft ?? this.yellowSoft,
      yellowDeep: yellowDeep ?? this.yellowDeep,
      yellowBg: yellowBg ?? this.yellowBg,
      violet: violet ?? this.violet,
      violetSoft: violetSoft ?? this.violetSoft,
      edgeSoft: edgeSoft ?? this.edgeSoft,
      edgePanelStrong: edgePanelStrong ?? this.edgePanelStrong,
    );
  }

  @override
  EizhuExt lerp(ThemeExtension<EizhuExt>? other, double t) {
    if (other is! EizhuExt) return this;
    return EizhuExt(
      accentBg: Color.lerp(accentBg, other.accentBg, t)!,
      linkSoft: Color.lerp(linkSoft, other.linkSoft, t)!,
      green: Color.lerp(green, other.green, t)!,
      greenBg: Color.lerp(greenBg, other.greenBg, t)!,
      red: Color.lerp(red, other.red, t)!,
      redDeep: Color.lerp(redDeep, other.redDeep, t)!,
      redBg: Color.lerp(redBg, other.redBg, t)!,
      yellow: Color.lerp(yellow, other.yellow, t)!,
      yellowSoft: Color.lerp(yellowSoft, other.yellowSoft, t)!,
      yellowDeep: Color.lerp(yellowDeep, other.yellowDeep, t)!,
      yellowBg: Color.lerp(yellowBg, other.yellowBg, t)!,
      violet: Color.lerp(violet, other.violet, t)!,
      violetSoft: Color.lerp(violetSoft, other.violetSoft, t)!,
      edgeSoft: Color.lerp(edgeSoft, other.edgeSoft, t)!,
      edgePanelStrong: Color.lerp(edgePanelStrong, other.edgePanelStrong, t)!,
    );
  }
}

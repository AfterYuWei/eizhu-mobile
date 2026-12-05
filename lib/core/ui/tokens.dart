import 'package:flutter/material.dart';

/// 触控界面的尺寸、间距与字体。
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

/// 移动端浅色和深色调色板。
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
    surfaceApp: Color(0xFFF4F5F2),
    chrome: Color(0xFFF4F5F2),
    panel: Color(0xFFFFFFFF),
    overlay: Color(0xFFFFFFFF),
    elevated: Color(0xFFEEF0EB),
    hover: Color(0xFFE4E8E1),
    active: Color(0xFFE4E8E1),
    inputFill: Color(0xFFEEF0EB),
    border: Color(0xFFD9D9DC),
    borderSubtle: Color(0xFFE7E7E9),
    edgeSoft: Color(0x1314181F), // rgba(20,24,31,0.075)
    edgePanelStrong: Color(0x3014181F), // rgba(20,24,31,0.19)
    fg: Color(0xFF171B17),
    fg2: Color(0xFF262C27),
    fg3: Color(0xFF515A52),
    fg4: Color(0xFF626C63),
    fg5: Color(0xFF7A847B),
    accent: Color(0xFF365C49),
    accentHi: Color(0xFF2C4D3C),
    accentBg: Color(0x14365C49),
    linkSoft: Color(0xFFE0EAE2),
    green: Color(0xFF287147),
    greenBg: Color(0x1A287147),
    red: Color(0xFFA53337),
    redDeep: Color(0xFF8C2529),
    redBg: Color(0x14A53337),
    yellow: Color(0xFF8B5B18),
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
    surfaceApp: Color(0xFF111412),
    chrome: Color(0xFF191E1A),
    panel: Color(0xFF191E1A),
    overlay: Color(0xFF1E2420),
    elevated: Color(0xFF232A25),
    hover: Color(0xFF2A332C),
    active: Color(0xFF303A32),
    inputFill: Color(0xFF282F29),
    border: Color(0xFF34353C),
    borderSubtle: Color(0xFF26272D),
    edgeSoft: Color(0x0FFFFFFF), // rgba(255,255,255,0.058)
    edgePanelStrong: Color(0x25FFFFFF), // rgba(255,255,255,0.145)
    fg: Color(0xFFEDEDED),
    fg2: Color(0xFFC5CDC5),
    fg3: Color(0xFFAEB9AF),
    fg4: Color(0xFF98A49B),
    fg5: Color(0xFF7C8A7F),
    accent: Color(0xFF8AB49A),
    accentHi: Color(0xFFA5CDB2),
    accentBg: Color(0x1F8AB49A),
    linkSoft: Color(0x29A5CDB2),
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

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path_parsing/path_parsing.dart';
import 'package:simple_icons/simple_icons.dart';

/// 服务器图标注册表：键名、中文 label 与图形与桌面端 `serverIcons.tsx` 同一套，
/// 同步来的 profile.icon（含连接自动识别的 `os-` 键）双端渲染一致。
///
/// 三类图形：
/// - 语义图标 → lucide（与桌面一致的键，如 server/terminal/cloud）；
/// - 品牌/系统图标（`os-` 前缀）→ simple-icons 字体字形（单色，随主题着色），
///   桌面端用自制彩色素材的四个例外走本地 asset / 内嵌路径；
/// - 旧版移动端键名做别名兜底（linux/mac/nas）。

const String defaultServerIcon = 'server';

/// 连接自动识别写出的图标键前缀。
const String autoServerIconPrefix = 'os-';

/// 桌面端同款规则：默认键、空值与 `os-` 前缀都由连接检测管理，
/// 后续连接可能刷新；手动选择的语义图标永不覆盖。
bool isAutoManagedServerIcon(String? icon) =>
    icon == null ||
    icon.isEmpty ||
    icon == defaultServerIcon ||
    icon.startsWith(autoServerIconPrefix);

/// 语义图标 + 旧键兜底（windows 无品牌字形，桌面端注册表亦无）。
const Map<String, IconData> _semanticIcons = {
  'server': LucideIcons.server,
  'terminal': LucideIcons.terminal,
  'database': LucideIcons.database,
  'cloud': LucideIcons.cloud,
  'harddrive': LucideIcons.hardDrive,
  'cpu': LucideIcons.cpu,
  'globe': LucideIcons.globe,
  'box': LucideIcons.box,
  'container': LucideIcons.container,
  'network': LucideIcons.network,
  'router': LucideIcons.router,
  'shield': LucideIcons.shield,
  'memory': LucideIcons.memoryStick,
  'layers': LucideIcons.layers,
  'gauge': LucideIcons.gauge,
  'server-cog': LucideIcons.serverCog,
  // 旧版移动端键名兜底。
  'windows': LucideIcons.appWindow,
};

/// 供编辑页手动选择的语义图标（键名与桌面端 `serverIcons.tsx` 一致）。
const List<(String key, String label)> selectableServerIcons = [
  ('server', '服务器'),
  ('terminal', '终端'),
  ('database', '数据库'),
  ('cloud', '云主机'),
  ('harddrive', '存储 / NAS'),
  ('cpu', '计算节点'),
  ('globe', '公网 / Web'),
  ('container', '容器'),
  ('network', '网络'),
  ('router', '路由器'),
  ('shield', '安全 / 堡垒'),
  ('layers', '集群'),
  ('gauge', '监控'),
  ('server-cog', '运维'),
  ('box', '沙箱'),
  ('memory', '缓存'),
];

String serverIconLabel(String? key) {
  if (key == null || key.isEmpty) return '自动识别';
  if (key.startsWith(autoServerIconPrefix)) {
    return '自动识别 (${key.substring(autoServerIconPrefix.length)})';
  }
  for (final (k, label) in selectableServerIcons) {
    if (k == key) return label;
  }
  return key;
}

/// 旧键 → 注册表键（cloud/windows 本身是键，无需别名）。
const Map<String, String> _legacyAliases = {
  'linux': 'os-linux',
  'mac': 'os-macos',
  'nas': 'harddrive',
};

/// 品牌/系统图标（simple-icons 字体字形；dart 包缺字形的见下方内嵌路径）。
const Map<String, IconData> _brandIcons = {
  'os-proxmox': SimpleIcons.proxmox,
  'os-truenas': SimpleIcons.truenas,
  'os-synology': SimpleIcons.synology,
  'os-qnap': SimpleIcons.qnap,
  'os-unraid': SimpleIcons.unraid,
  'os-openmediavault': SimpleIcons.openmediavault,
  'os-openwrt': SimpleIcons.openwrt,
  'os-opnsense': SimpleIcons.opnsense,
  'os-pfsense': SimpleIcons.pfsense,
  'os-mikrotik': SimpleIcons.mikrotik,
  'os-ubuntu': SimpleIcons.ubuntu,
  'os-debian': SimpleIcons.debian,
  'os-linuxmint': SimpleIcons.linuxmint,
  'os-popos': SimpleIcons.popos,
  'os-elementary': SimpleIcons.elementary,
  'os-deepin': SimpleIcons.deepin,
  'os-raspberrypi': SimpleIcons.raspberrypi,
  'os-kali': SimpleIcons.kalilinux,
  'os-rocky': SimpleIcons.rockylinux,
  'os-almalinux': SimpleIcons.almalinux,
  'os-centos': SimpleIcons.centos,
  'os-redhat': SimpleIcons.redhat,
  'os-fedora': SimpleIcons.fedora,
  'os-alpine': SimpleIcons.alpinelinux,
  'os-manjaro': SimpleIcons.manjaro,
  'os-archlinux': SimpleIcons.archlinux,
  'os-endeavouros': SimpleIcons.endeavouros,
  'os-gentoo': SimpleIcons.gentoo,
  'os-nixos': SimpleIcons.nixos,
  'os-voidlinux': SimpleIcons.voidlinux,
  'os-slackware': SimpleIcons.slackware,
  'os-opensuse': SimpleIcons.opensuse,
  'os-photon': SimpleIcons.photon,
  'os-freebsd': SimpleIcons.freebsd,
  'os-openbsd': SimpleIcons.openbsd,
  'os-netbsd': SimpleIcons.netbsd,
  'os-macos': SimpleIcons.macos,
  'os-linux': SimpleIcons.linux,
};

/// 桌面端用彩色官方素材的键（官方 logo 多彩，不适合字体单色化）。
const Map<String, String> _assetIcons = {
  'os-fnos': 'assets/server-icons/fnos.png',
  'os-amazonlinux': 'assets/server-icons/amazon-linux.png',
  'os-oraclelinux': 'assets/server-icons/oracle-linux.png',
};

/// IconTheme 无色时的兜底（设计系统墨色）。
const Color _fallbackColor = Color(0xFF0A0A0A);

/// simple-icons 上游已移除 umbrel，路径取自桌面端锁定的同版本数据。
const String _umbrelPath =
    'M11.853 8.302c2.628-.05 4.698.656 6.303 2.05 1.166 1.01 2.14 2.43 2.895 4.305a7.584 7.584 0 0 0-1.818-.21c-1.345 0-2.552.31-3.558.987-1.127-.687-2.339-1.049-3.623-1.049-1.313 0-2.573.378-3.77 1.087-1.154-.726-2.456-1.087-3.875-1.087-.513 0-1.003.048-1.466.147.678-1.724 1.575-3.054 2.664-4.028 1.557-1.393 3.607-2.15 6.248-2.202zM1.842 17.616c.04-.037.078-.076.112-.119.48-.557 1.233-.91 2.453-.91 1.151 0 2.139.32 3.002.952l.035.025c.469.35 1.108.364 1.592.036 1.032-.698 2.032-1.014 3.017-1.014.967 0 1.906.304 2.836.965l.02.014a1.376 1.376 0 0 0 1.699-.078c.614-.53 1.455-.84 2.625-.84 1.232 0 2.186.344 2.94.98a1.092 1.092 0 0 0 .435.235 1.095 1.095 0 0 0 .806-.087 1.103 1.103 0 0 0 .547-1.267c-.873-3.383-2.3-6.03-4.363-7.82-2.084-1.808-4.712-2.646-7.787-2.588-3.063.06-5.653.955-7.673 2.762-2.003 1.793-3.344 4.39-4.104 7.67a1.1 1.1 0 0 0 1.807 1.083z';

/// 按 key 解析为图标 Widget。单色图形跟随 [color]（缺省取 IconTheme）。
Widget serverIcon(String? key, {double size = 20, Color? color}) {
  var k = (key == null || key.isEmpty) ? defaultServerIcon : key;
  k = _legacyAliases[k] ?? k;
  final semantic = _semanticIcons[k];
  if (semantic != null) return Icon(semantic, size: size, color: color);
  final brand = _brandIcons[k];
  if (brand != null) return Icon(brand, size: size, color: color);
  final asset = _assetIcons[k];
  if (asset != null) {
    return Image.asset(asset, width: size, height: size, fit: BoxFit.contain);
  }
  if (k == 'os-umbrel') {
    return _SvgPathIcon(path: _umbrelPath, size: size, color: color);
  }
  if (k == 'os-casaos') {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _CasaOsPainter()),
    );
  }
  // 未知键回落默认服务器图标。
  return Icon(_semanticIcons[defaultServerIcon], size: size, color: color);
}

/// 单色 SVG path 图形（与 Icon 同构：无 color 时取 IconTheme）。
class _SvgPathIcon extends StatelessWidget {
  final String path;
  final double size;
  final Color? color;

  const _SvgPathIcon({required this.path, required this.size, this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _SvgPathPainter(
          path,
          color ?? IconTheme.of(context).color ?? _fallbackColor,
        ),
      ),
    );
  }
}

/// SimpleIcons 与 umbrel 同为 24×24 viewBox 的填充路径。
class _SvgPathPainter extends CustomPainter {
  final ui.Path _path;
  final Color color;

  _SvgPathPainter(String pathData, this.color) : _path = _svgPath(pathData);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 24;
    canvas.save();
    canvas.scale(scale);
    canvas.drawPath(_path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SvgPathPainter oldDelegate) => oldDelegate.color != color;
}

class _UiPathBuilder extends PathProxy {
  final ui.Path path = ui.Path();

  @override
  void close() => path.close();

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);
}

/// SVG path 数据 → ui.Path（弧/二次曲线由 SvgPathNormalizer 归一为三次贝塞尔）。
ui.Path _svgPath(String data) {
  final builder = _UiPathBuilder();
  writeSvgPathDataToPath(data, builder);
  return builder.path;
}

/// CasaOS 官方三圆多彩标志（桌面端同源 SVG，267×267 viewBox，
/// 三个正圆 + 0.95 不透明度，按 SVG 顺序叠放）。
class _CasaOsPainter extends CustomPainter {
  static const _opacity = 0.95;

  static const _circles = [
    (Offset(67.25, 154.664), 66.25, Color(0xFF4CE7FF)),
    (Offset(133.5, 130.599), 90.599, Color(0xFF0067C2)),
    (Offset(199.75, 154.664), 66.25, Color(0xFF4CE7FF)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 267;
    canvas.save();
    canvas.scale(scale);
    for (final (center, radius, color) in _circles) {
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = color.withValues(alpha: _opacity),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CasaOsPainter oldDelegate) => false;
}

/// 连接后系统识别：探测命令与判定逻辑逐字移植桌面端
/// `packages/core/src/ssh/metrics.ts`（INFO_COMMAND / parseInfo），
/// 保证双端对同一台服务器识别出同一个 `os-` 图标键。
library;

/// 只取识别相关段（桌面 INFO_COMMAND 的主机名/系统/产品/内核部分，
/// 去掉指标采集段）。`===X===` 分段协议与桌面 sections() 一致。
const String detectInfoCommand =
    "\nprintf '===HOSTNAME===\\n'; (hostname -f 2>/dev/null || hostname)\n"
    "printf '===OS===\\n'; (awk '/^PRETTY_NAME=/{sub(/^[^=]*=/, \"\"); gsub(/^\"|\"\$/, \"\"); print; exit}' /etc/os-release 2>/dev/null || uname -s)\n"
    "printf '===OS_ID===\\n'; awk -F= '/^ID=/{gsub(/^\"|\"\$/, \"\", \$2); print tolower(\$2); exit}' /etc/os-release 2>/dev/null\n"
    "printf '===OS_LIKE===\\n'; awk '/^ID_LIKE=/{sub(/^[^=]*=/, \"\"); gsub(/^\"|\"\$/, \"\"); print tolower(\$0); exit}' /etc/os-release 2>/dev/null\n"
    "printf '===PRODUCT===\\n';\n"
    "if [ -d /usr/trim ] || [ -S /run/trim_cgi.socket ]; then echo fnos\n"
    "elif command -v pveversion >/dev/null 2>&1 || [ -d /etc/pve ]; then echo proxmox\n"
    "elif command -v midclt >/dev/null 2>&1 && [ -e /etc/version ]; then echo truenas\n"
    "elif [ -e /etc/synoinfo.conf ] || [ -e /etc.defaults/VERSION ]; then echo synology\n"
    "elif [ -e /etc/config/uLinux.conf ]; then echo qnap\n"
    "elif [ -e /etc/unraid-version ]; then echo unraid\n"
    "elif [ -e /etc/openmediavault/config.xml ] || command -v omv-confdbadm >/dev/null 2>&1; then echo openmediavault\n"
    "elif [ -e /etc/openwrt_release ] || [ -e /etc/openwrt_version ] || command -v uci >/dev/null 2>&1; then echo openwrt\n"
    "elif command -v opnsense-version >/dev/null 2>&1 || [ -e /usr/local/etc/opnsense-update.conf ]; then echo opnsense\n"
    "elif command -v pfSsh.php >/dev/null 2>&1 || [ -e /etc/inc/globals.inc ]; then echo pfsense\n"
    "elif [ -e /etc/vyos-version ] || [ -d /opt/vyatta ]; then echo vyos\n"
    "elif [ -e /etc/yunohost ]; then echo yunohost\n"
    "elif command -v casaos-cli >/dev/null 2>&1 || [ -d /etc/casaos ]; then echo casaos\n"
    "elif [ -d /home/umbrel/umbrel ] || [ -d /umbrel ]; then echo umbrel\n"
    "fi\n"
    "printf '===KERNEL===\\n'; uname -r\n";

/// `===KEY===` 分段解析（桌面 sections() 同款）。
Map<String, String> _sections(String output) {
  final result = <String, String>{};
  final keyRe = RegExp(r'^===([A-Z0-9_]+)===$');
  String key = '';
  for (final rawLine in output.split('\n')) {
    final line = rawLine.trim();
    final match = keyRe.firstMatch(line);
    if (match != null) {
      key = match.group(1)!;
      result[key] = '';
    } else if (key.isNotEmpty) {
      result[key] = '${result[key]}$line\n';
    }
  }
  return result.map((k, v) => MapEntry(k, v.trim()));
}

const List<String> _products = [
  'fnos',
  'proxmox',
  'truenas',
  'synology',
  'qnap',
  'unraid',
  'openmediavault',
  'openwrt',
  'opnsense',
  'pfsense',
  'vyos',
  'yunohost',
  'casaos',
  'umbrel',
];

/// (os-release ID/ID_LIKE/PRETTY_NAME 中的候选名, 图标键) —— 与桌面同序，
/// 先命中先得。
const List<(List<String>, String)> _families = [
  (['openwrt', 'lede', 'immortalwrt'], 'openwrt'),
  (['opnsense'], 'opnsense'),
  (['pfsense'], 'pfsense'),
  (['routeros', 'mikrotik'], 'mikrotik'),
  (['vyos', 'vyatta'], 'vyos'),
  (['yunohost'], 'yunohost'),
  (['ubuntu'], 'ubuntu'),
  (['linuxmint'], 'linuxmint'),
  (['pop', 'pop-os'], 'popos'),
  (['elementary'], 'elementary'),
  (['deepin'], 'deepin'),
  (['raspbian'], 'raspberrypi'),
  (['kali'], 'kali'),
  (['debian'], 'debian'),
  (['rocky'], 'rocky'),
  (['almalinux'], 'almalinux'),
  (['centos'], 'centos'),
  (['rhel'], 'redhat'),
  (['fedora'], 'fedora'),
  (['alpine'], 'alpine'),
  (['manjaro'], 'manjaro'),
  (['endeavouros'], 'endeavouros'),
  (['arch', 'archlinux'], 'archlinux'),
  (['gentoo'], 'gentoo'),
  (['nixos'], 'nixos'),
  (['void', 'voidlinux'], 'voidlinux'),
  (['slackware'], 'slackware'),
  (['opensuse', 'suse', 'sles'], 'opensuse'),
  (['amzn'], 'amazonlinux'),
  (['ol'], 'oraclelinux'),
  (['photon'], 'photon'),
  (['openbsd'], 'openbsd'),
  (['netbsd'], 'netbsd'),
  (['freebsd'], 'freebsd'),
  (['darwin', 'macos'], 'macos'),
];

/// 探测输出 → `os-xxx` 图标键（桌面 parseInfo 同款判定：
/// PRODUCT 探测优先，其次 os-release ID/ID_LIKE/名称，最后内核字符串）。
String? parseDetectedIconKey(String output) {
  final v = _sections(output);
  final os = v['OS'] ?? '';
  final identity = '${v['OS_ID'] ?? ''} ${v['OS_LIKE'] ?? ''} $os'.toLowerCase();
  final product = v['PRODUCT'];
  bool has(String name) => identity.split(RegExp(r'[^a-z0-9-]+')).contains(name);
  final kernel = (v['KERNEL'] ?? '').toLowerCase();
  String detected = '';
  if (product != null && product.isNotEmpty && _products.contains(product)) {
    detected = product;
  } else {
    for (final (names, key) in _families) {
      if (names.any(has)) {
        detected = key;
        break;
      }
    }
    if (detected.isEmpty) {
      for (final s in ['openbsd', 'netbsd', 'freebsd', 'darwin']) {
        if (kernel.contains(s)) {
          detected = s;
          break;
        }
      }
    }
  }
  if (detected.isEmpty) return 'os-linux';
  return 'os-${detected == 'darwin' ? 'macos' : detected}';
}

import 'package:flutter_test/flutter_test.dart';

import 'package:eizhu_mobile/features/terminal/os_detect.dart';

void main() {
  group('parseDetectedIconKey', () {
    test('os-release ID 识别 Ubuntu', () {
      const output = '===HOSTNAME===\nweb01\n'
          '===OS===\nUbuntu 22.04.4 LTS\n'
          '===OS_ID===\nubuntu\n'
          '===OS_LIKE===\ndebian\n'
          '===PRODUCT===\n\n'
          '===KERNEL===\n5.15.0-101-generic\n';
      expect(parseDetectedIconKey(output), 'os-ubuntu');
    });

    test('PRODUCT 探测优先于 os-release（fnOS 底层 Debian）', () {
      const output = '===HOSTNAME===\nnas\n'
          '===OS===\nDebian GNU/Linux 12 (bookworm)\n'
          '===OS_ID===\ndebian\n'
          '===OS_LIKE===\n\n'
          '===PRODUCT===\nfnos\n'
          '===KERNEL===\n6.1.0-18-amd64\n';
      expect(parseDetectedIconKey(output), 'os-fnos');
    });

    test('ID_LIKE 兜底（CentOS Stream → rocky 系无，走 centos）', () {
      const output = '===HOSTNAME===\nweb\n'
          '===OS===\nCentOS Stream 9\n'
          '===OS_ID===\ncentos\n'
          '===OS_LIKE===\nrhel fedora centos\n'
          '===PRODUCT===\n\n'
          '===KERNEL===\n5.14.0\n';
      expect(parseDetectedIconKey(output), 'os-centos');
    });

    test('无 os-release 时按内核字符串识别 macOS', () {
      const output = '===HOSTNAME===\nmac\n'
          '===OS===\nDarwin\n'
          '===OS_ID===\n\n'
          '===OS_LIKE===\n\n'
          '===PRODUCT===\n\n'
          '===KERNEL===\nDarwin Kernel Version 24.0.0\n';
      expect(parseDetectedIconKey(output), 'os-macos');
    });

    test('识别不出时回落 os-linux', () {
      expect(parseDetectedIconKey('garbage'), 'os-linux');
      expect(parseDetectedIconKey(''), 'os-linux');
    });
  });
}

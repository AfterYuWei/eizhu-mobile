import 'package:eizhu_mobile/core/settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('默认设置：主题跟随系统、终端字号 13.5', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final settings = container.read(appSettingsProvider);
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.terminalFontSize, AppSettings.defaultTerminalFontSize);
    expect(settings.themeModeLabel, '跟随系统');
  });

  test('写入即时生效并持久化；重启（新容器）后读回', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container
        .read(appSettingsProvider.notifier)
        .setThemeMode(ThemeMode.dark);
    await container
        .read(appSettingsProvider.notifier)
        .setTerminalFontSize(16);

    expect(container.read(appSettingsProvider).themeMode, ThemeMode.dark);
    expect(container.read(appSettingsProvider).terminalFontSize, 16);
    expect(container.read(appSettingsProvider).themeModeLabel, '深色');

    // 模拟进程重启：用持久化的值重建容器，异步加载完成后应恢复。
    final prefs = await SharedPreferences.getInstance();
    final stored = <String, Object>{};
    final mode = prefs.getInt('app.themeMode');
    if (mode != null) stored['app.themeMode'] = mode;
    final size = prefs.getDouble('app.terminalFontSize');
    if (size != null) stored['app.terminalFontSize'] = size;
    SharedPreferences.setMockInitialValues(stored);
    final container2 = ProviderContainer();
    addTearDown(container2.dispose);
    await _waitLoaded(container2);

    expect(container2.read(appSettingsProvider).themeMode, ThemeMode.dark);
    expect(container2.read(appSettingsProvider).terminalFontSize, 16);
  });

  test('themeModeLabelOf 覆盖三种模式', () {
    expect(AppSettings.themeModeLabelOf(ThemeMode.system), '跟随系统');
    expect(AppSettings.themeModeLabelOf(ThemeMode.light), '浅色');
    expect(AppSettings.themeModeLabelOf(ThemeMode.dark), '深色');
  });
}

/// 轮询等待异步 _load 应用持久化值（getInstance 经 mock 通道，回包
/// 不保证在单个微任务/定时器轮内完成）。
Future<void> _waitLoaded(ProviderContainer container) async {
  for (var i = 0; i < 50; i++) {
    await Future<void>.delayed(Duration.zero);
    if (container.read(appSettingsProvider).terminalFontSize == 16) return;
  }
  fail('设置异步加载未完成');
}

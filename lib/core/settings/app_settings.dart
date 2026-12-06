import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../update/app_updates.dart';

/// 终端字体大小预设（设置页选择列表）。
const List<double> kTerminalFontSizeChoices = [
  12,
  13,
  13.5,
  14,
  15,
  16,
  17,
  18,
];

/// 本地应用设置（仅存本机 SharedPreferences，不参与云同步）。
class AppSettings {
  final ThemeMode themeMode;
  final double terminalFontSize;
  final AppUpdateChannel updateChannel;

  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.terminalFontSize = defaultTerminalFontSize,
    this.updateChannel = AppUpdateChannel.stable,
  });

  static const double defaultTerminalFontSize = 13.5;

  /// 主题模式的展示文案（根页 subtitle 与外观页共用）。
  String get themeModeLabel => themeModeLabelOf(themeMode);

  static String themeModeLabelOf(ThemeMode mode) => switch (mode) {
    ThemeMode.system => '跟随系统',
    ThemeMode.light => '浅色',
    ThemeMode.dark => '深色',
  };

  AppSettings copyWith({
    ThemeMode? themeMode,
    double? terminalFontSize,
    AppUpdateChannel? updateChannel,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      terminalFontSize: terminalFontSize ?? this.terminalFontSize,
      updateChannel: updateChannel ?? this.updateChannel,
    );
  }
}

/// 设置控制器：先以默认值渲染，异步读回持久化值；写入即时生效并落盘。
class AppSettingsController extends Notifier<AppSettings> {
  static const _kThemeMode = 'app.themeMode';
  static const _kTerminalFontSize = 'app.terminalFontSize';
  static const _kUpdateChannel = 'app.updateChannel';

  SharedPreferences? _prefs;
  late Future<void> _loaded;

  Future<void> get loaded => _loaded;

  @override
  AppSettings build() {
    _loaded = _load();
    return const AppSettings();
  }

  Future<void> _load() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    // 异步间隙后 provider 可能已被重建/销毁（如测试或热重载），不再回写。
    if (!ref.mounted) return;
    final modeIndex = prefs.getInt(_kThemeMode);
    final size = prefs.getDouble(_kTerminalFontSize);
    state = AppSettings(
      themeMode:
          modeIndex != null &&
              modeIndex >= 0 &&
              modeIndex < ThemeMode.values.length
          ? ThemeMode.values[modeIndex]
          : state.themeMode,
      terminalFontSize: size ?? state.terminalFontSize,
      updateChannel:
          prefs.getString(_kUpdateChannel) == AppUpdateChannel.preview.name
          ? AppUpdateChannel.preview
          : AppUpdateChannel.stable,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setInt(_kThemeMode, mode.index);
  }

  Future<void> setTerminalFontSize(double size) async {
    state = state.copyWith(terminalFontSize: size);
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setDouble(_kTerminalFontSize, size);
  }

  Future<bool> setUpdateChannel(AppUpdateChannel channel) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    final saved = await prefs.setString(_kUpdateChannel, channel.name);
    if (saved && ref.mounted) state = state.copyWith(updateChannel: channel);
    return saved;
  }
}

final NotifierProvider<AppSettingsController, AppSettings> appSettingsProvider =
    NotifierProvider<AppSettingsController, AppSettings>(
      AppSettingsController.new,
    );

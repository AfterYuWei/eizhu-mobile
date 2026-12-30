import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/terminal/terminal_themes.dart';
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

/// 终端配色偏好（独立于应用整体深浅外观；仅在 Eizhu 默认配色方案时生效）。
enum TerminalThemePreference {
  system('跟随外观'),
  dark('始终深色'),
  light('始终浅色');

  const TerminalThemePreference(this.label);
  final String label;
}

/// 界面语言偏好（支持自动跟随系统、简体中文、English）。
enum AppLanguage {
  system('自动', 'Auto', null),
  zh('简体中文', '简体中文', Locale('zh')),
  en('English', 'English', Locale('en'));

  const AppLanguage(this.zhLabel, this.enLabel, this.locale);

  final String zhLabel;
  final String enLabel;
  final Locale? locale;
}

/// 本地应用设置（仅存本机 SharedPreferences，不参与云同步）。
class AppSettings {
  final ThemeMode themeMode;
  final double terminalFontSize;
  final TerminalThemePreference terminalTheme;
  final TerminalColorSchemeId terminalScheme;
  final bool autoReconnect;
  final AppLanguage language;
  final AppUpdateChannel updateChannel;

  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.terminalFontSize = defaultTerminalFontSize,
    this.terminalTheme = TerminalThemePreference.system,
    this.terminalScheme = TerminalColorSchemeId.eizhu,
    this.autoReconnect = true,
    this.language = AppLanguage.zh,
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
    TerminalThemePreference? terminalTheme,
    TerminalColorSchemeId? terminalScheme,
    bool? autoReconnect,
    AppLanguage? language,
    AppUpdateChannel? updateChannel,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      terminalFontSize: terminalFontSize ?? this.terminalFontSize,
      terminalTheme: terminalTheme ?? this.terminalTheme,
      terminalScheme: terminalScheme ?? this.terminalScheme,
      autoReconnect: autoReconnect ?? this.autoReconnect,
      language: language ?? this.language,
      updateChannel: updateChannel ?? this.updateChannel,
    );
  }
}

/// 设置控制器：先以默认值渲染，异步读回持久化值；写入即时生效并落盘。
class AppSettingsController extends Notifier<AppSettings> {
  static const _kThemeMode = 'app.themeMode';
  static const _kTerminalFontSize = 'app.terminalFontSize';
  static const _kTerminalTheme = 'app.terminalTheme';
  static const _kTerminalScheme = 'app.terminalScheme';
  static const _kAutoReconnect = 'app.autoReconnect';
  static const _kLanguage = 'app.language';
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
    if (!ref.mounted) return;
    final modeIndex = prefs.getInt(_kThemeMode);
    final size = prefs.getDouble(_kTerminalFontSize);
    final termThemeIndex = prefs.getInt(_kTerminalTheme);
    final schemeName = prefs.getString(_kTerminalScheme);
    final autoReconnect = prefs.getBool(_kAutoReconnect);
    final langName = prefs.getString(_kLanguage);
    state = AppSettings(
      themeMode:
          modeIndex != null &&
              modeIndex >= 0 &&
              modeIndex < ThemeMode.values.length
          ? ThemeMode.values[modeIndex]
          : state.themeMode,
      terminalFontSize: size ?? state.terminalFontSize,
      terminalTheme:
          termThemeIndex != null &&
              termThemeIndex >= 0 &&
              termThemeIndex < TerminalThemePreference.values.length
          ? TerminalThemePreference.values[termThemeIndex]
          : state.terminalTheme,
      terminalScheme:
          TerminalColorSchemeId.values
              .where((s) => s.name == schemeName)
              .firstOrNull ??
          state.terminalScheme,
      autoReconnect: autoReconnect ?? state.autoReconnect,
      language:
          AppLanguage.values.where((l) => l.name == langName).firstOrNull ??
          state.language,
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

  Future<void> setTerminalTheme(TerminalThemePreference pref) async {
    state = state.copyWith(terminalTheme: pref);
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setInt(_kTerminalTheme, pref.index);
  }

  Future<void> setTerminalScheme(TerminalColorSchemeId scheme) async {
    state = state.copyWith(terminalScheme: scheme);
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString(_kTerminalScheme, scheme.name);
  }

  Future<void> setAutoReconnect(bool enabled) async {
    state = state.copyWith(autoReconnect: enabled);
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoReconnect, enabled);
  }

  Future<void> setLanguage(AppLanguage language) async {
    state = state.copyWith(language: language);
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString(_kLanguage, language.name);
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

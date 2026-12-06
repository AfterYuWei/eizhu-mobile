import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/settings/app_settings.dart';
import '../../core/update/app_updates.dart';

const _updateChannel = MethodChannel('eizhu/updates');

void showUpdateNotice(BuildContext context, AppUpdate update) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(
    SnackBar(
      content: Text('发现新版本 ${update.version}'),
      duration: const Duration(seconds: 10),
      action: SnackBarAction(
        label: '下载 APK',
        onPressed: () async {
          try {
            await _updateChannel.invokeMethod<void>(
              'openDownload',
              update.downloadUrl.toString(),
            );
          } on PlatformException {
            if (messenger.mounted) {
              messenger.showSnackBar(
                const SnackBar(content: Text('无法打开 APK 下载链接')),
              );
            }
          }
        },
      ),
    ),
  );
}

class AutomaticUpdateCheck extends ConsumerStatefulWidget {
  const AutomaticUpdateCheck({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AutomaticUpdateCheck> createState() =>
      _AutomaticUpdateCheckState();
}

class _AutomaticUpdateCheckState extends ConsumerState<AutomaticUpdateCheck> {
  static const _lastCheckKey = 'app.lastUpdateCheck';
  static const _interval = Duration(days: 1);
  static const _retryInterval = Duration(minutes: 15);

  late final AppLifecycleListener _listener;
  final _lastAttempts = <AppUpdateChannel, DateTime>{};
  ({AppUpdateChannel channel, AppUpdate update})? _pendingNotice;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onResume: _onForeground);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onForeground());
  }

  void _onForeground() {
    if (!mounted) return;
    final notice = _pendingNotice;
    _pendingNotice = null;
    if (notice != null &&
        notice.channel == ref.read(appSettingsProvider).updateChannel) {
      showUpdateNotice(context, notice.update);
    }
    unawaited(_check());
  }

  Future<void> _check() async {
    final now = DateTime.now();
    try {
      await ref.read(appSettingsProvider.notifier).loaded;
      if (!mounted) return;
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final channel = ref.read(appSettingsProvider).updateChannel;
      final lastAttempt = _lastAttempts[channel];
      if (lastAttempt != null && now.difference(lastAttempt) < _retryInterval) {
        return;
      }
      _lastAttempts[channel] = now;

      final checkKey = '$_lastCheckKey.${channel.name}';
      final lastCheck = prefs.getInt(checkKey);
      if (lastCheck != null) {
        final elapsed = now.difference(
          DateTime.fromMillisecondsSinceEpoch(lastCheck),
        );
        if (!elapsed.isNegative && elapsed < _interval) return;
      }

      final update = await ref.read(appUpdatesProvider).check(channel);
      if (!mounted) return;
      if (update != null &&
          channel == ref.read(appSettingsProvider).updateChannel) {
        if (WidgetsBinding.instance.lifecycleState ==
            AppLifecycleState.resumed) {
          showUpdateNotice(context, update);
        } else {
          _pendingNotice = (channel: channel, update: update);
        }
      }
      await prefs.setInt(checkKey, now.millisecondsSinceEpoch);
    } on Exception catch (error) {
      debugPrint('自动检查更新失败：$error');
    }
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

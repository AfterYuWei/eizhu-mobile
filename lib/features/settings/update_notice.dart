import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  DateTime? _lastAttempt;
  AppUpdate? _pendingNotice;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onResume: _onForeground);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onForeground());
  }

  void _onForeground() {
    if (!mounted) return;
    final update = _pendingNotice;
    if (update != null) {
      _pendingNotice = null;
      showUpdateNotice(context, update);
    }
    unawaited(_check());
  }

  Future<void> _check() async {
    final now = DateTime.now();
    final lastAttempt = _lastAttempt;
    if (lastAttempt != null && now.difference(lastAttempt) < _retryInterval) {
      return;
    }
    _lastAttempt = now;

    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final lastCheck = prefs.getInt(_lastCheckKey);
      if (lastCheck != null) {
        final elapsed = now.difference(
          DateTime.fromMillisecondsSinceEpoch(lastCheck),
        );
        if (!elapsed.isNegative && elapsed < _interval) return;
      }

      final update = await ref.read(appUpdatesProvider).check();
      if (!mounted) return;
      if (update != null) {
        if (WidgetsBinding.instance.lifecycleState ==
            AppLifecycleState.resumed) {
          showUpdateNotice(context, update);
        } else {
          _pendingNotice = update;
        }
      }
      await prefs.setInt(_lastCheckKey, now.millisecondsSinceEpoch);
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

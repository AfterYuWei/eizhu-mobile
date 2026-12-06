import 'package:dio/dio.dart';
import 'package:eizhu_mobile/core/ui/theme.dart';
import 'package:eizhu_mobile/core/update/app_updates.dart';
import 'package:eizhu_mobile/features/settings/about_page.dart';
import 'package:eizhu_mobile/features/settings/update_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Dio client;
  late AppUpdates updates;
  late Map<String, Object> release;
  late int status;
  late int requests;

  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Eizhu',
      packageName: 'com.yuweinfo.eizhu_mobile',
      version: '1.9.2',
      buildNumber: '4',
      buildSignature: '',
    );
    release = {
      'tag_name': 'v1.10.0',
      'draft': false,
      'prerelease': false,
      'assets': [
        {
          'name': 'eizhu-mobile-android-v1.10.0.apk',
          'state': 'uploaded',
          'size': 100,
          'browser_download_url': 'https://example.com/custom.apk',
        },
      ],
    };
    status = 200;
    requests = 0;
    client = Dio();
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests++;
          expect(options.uri.host, 'api.github.com');
          expect(
            options.uri.path,
            '/repos/AfterYuWei/eizhu-mobile/releases/latest',
          );
          final response = Response<Object?>(
            requestOptions: options,
            data: release,
            statusCode: status,
          );
          if (options.validateStatus(status)) {
            handler.resolve(response);
          } else {
            handler.reject(
              DioException.badResponse(
                statusCode: status,
                requestOptions: options,
                response: response,
              ),
            );
          }
        },
      ),
    );
    updates = AppUpdates(client);
  });
  tearDown(() => client.close(force: true));

  test('按数字比较版本，只使用官方 APK 地址并合并并行请求', () async {
    final first = updates.check();
    expect(identical(first, updates.check()), isTrue);
    final update = await first;
    expect(requests, 1);
    expect(update?.version, '1.10.0');
    expect(
      update?.downloadUrl.toString(),
      'https://github.com/AfterYuWei/eizhu-mobile/releases/download/'
      'v1.10.0/eizhu-mobile-android-v1.10.0.apk',
    );
  });

  test('同版本、旧版本、预发布、缺少 APK 或上传未完成时不提示', () async {
    for (final tag in ['v1.9.2', 'v1.9.1']) {
      release['tag_name'] = tag;
      release['assets'] = [
        {
          'name': 'eizhu-mobile-android-$tag.apk',
          'state': 'uploaded',
          'size': 100,
        },
      ];
      expect(await updates.check(), isNull);
    }

    release['tag_name'] = 'v1.10.0';
    release['assets'] = [
      {
        'name': 'eizhu-mobile-android-v1.10.0.apk',
        'state': 'uploaded',
        'size': 100,
      },
    ];
    release['prerelease'] = true;
    expect(await updates.check(), isNull);

    release['prerelease'] = false;
    release['assets'] = [
      {
        'name': 'eizhu-mobile-android-v1.10.0.apk',
        'state': 'starter',
        'size': 0,
      },
    ];
    expect(await updates.check(), isNull);
    release['assets'] = <Object>[];
    expect(await updates.check(), isNull);
  });

  test('无 Release 时无可用更新，服务失败可重试', () async {
    status = 404;
    expect(await updates.check(), isNull);
    status = 503;
    await expectLater(updates.check(), throwsA(isA<DioException>()));
    status = 200;
    expect(await updates.check(), isNotNull);
  });

  testWidgets('自动检查在启动时提示，并在重开时遵守检查间隔', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    Future<void> startApp() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appUpdatesProvider.overrideWithValue(updates)],
          child: const MaterialApp(
            home: AutomaticUpdateCheck(child: Scaffold(body: Text('服务器'))),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await startApp();
    expect(requests, 1);
    expect(find.text('发现新版本 1.10.0'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());

    await startApp();
    expect(requests, 1);
    expect(find.text('发现新版本 1.10.0'), findsNothing);
  });

  testWidgets('关于页可以检查更新并打开 APK 下载链接', (tester) async {
    const channel = MethodChannel('eizhu/updates');
    MethodCall? opened;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      opened = call;
      return null;
    });
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appUpdatesProvider.overrideWithValue(updates)],
        child: MaterialApp(theme: EizhuTheme.light(), home: const AboutPage()),
      ),
    );
    await tester.tap(find.text('检查更新'));
    await tester.pumpAndSettle();
    expect(find.text('发现新版本 1.10.0'), findsOneWidget);
    await tester.tap(find.text('下载 APK'));
    await tester.pumpAndSettle();
    expect(opened?.method, 'openDownload');
    expect(
      opened?.arguments,
      endsWith('/v1.10.0/eizhu-mobile-android-v1.10.0.apk'),
    );
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));
}

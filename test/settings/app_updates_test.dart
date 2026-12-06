import 'package:dio/dio.dart';
import 'package:eizhu_mobile/core/settings/app_settings.dart';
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

Map<String, Object> release(
  String tag,
  int build, {
  bool preview = false,
  bool draft = false,
  bool complete = true,
}) => {
  'tag_name': tag,
  'draft': draft,
  'prerelease': preview,
  'assets': [
    {
      'name': 'eizhu-mobile-android-$tag.apk',
      'state': complete ? 'uploaded' : 'starter',
      'size': complete ? 100 : 0,
      'label': 'Android build $build',
      'browser_download_url': 'https://example.com/custom.apk',
    },
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Dio client;
  late AppUpdates updates;
  late Map<String, Object> stableRelease;
  late List<Map<String, Object>> previewReleases;
  late List<String> requests;
  late int status;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Eizhu',
      packageName: 'com.yuweinfo.eizhu_mobile',
      version: '0.1.0-pre.abcdef12',
      buildNumber: '10',
      buildSignature: '',
    );

    stableRelease = release('v0.1.0', 11);
    previewReleases = [release('v0.1.0-pre.abcdef34', 12, preview: true)];
    requests = [];
    status = 200;
    client = Dio();
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options.uri.path);
          expect(options.uri.host, 'api.github.com');
          final response = Response<Object?>(
            requestOptions: options,
            data: options.uri.path.endsWith('/latest')
                ? stableRelease
                : previewReleases,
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

  test('同通道合并并行请求，正式版和预发布各自查找 APK', () async {
    final first = updates.check(AppUpdateChannel.stable);
    expect(identical(first, updates.check(AppUpdateChannel.stable)), isTrue);
    final preview = updates.check(AppUpdateChannel.preview);
    expect(identical(first, preview), isFalse);
    final stableResult = await first;
    expect(stableResult?.version, '0.1.0');
    expect(
      stableResult?.downloadUrl.toString(),
      'https://github.com/AfterYuWei/eizhu-mobile/releases/download/'
      'v0.1.0/eizhu-mobile-android-v0.1.0.apk',
    );
    expect((await preview)?.version, '0.1.0-pre.abcdef34');
    expect(
      requests,
      unorderedEquals([
        '/repos/AfterYuWei/eizhu-mobile/releases/latest',
        '/repos/AfterYuWei/eizhu-mobile/releases',
      ]),
    );
  });

  test('预发布按 Android 构建号选出最新可安装包', () async {
    previewReleases = [
      release('v0.1.0-pre.abcdef11', 14, preview: true),
      release('v0.1.1', 20),
      release('v0.1.1-pre.abcdefab', 16, preview: true, complete: false),
      release('v0.1.0-pre.12345678', 15, preview: true),
      release('v0.1.1-pre.abcdef10', 17, preview: true, draft: true),
      release('v0.1.1-pre.nohash', 18, preview: true),
      release('v0.1.0-pre.abcdef12', 10, preview: true),
    ];
    expect(
      (await updates.check(AppUpdateChannel.preview))?.version,
      '0.1.0-pre.12345678',
    );
  });

  test('切换到正式通道时不会提供构建号相同或更低的 APK', () async {
    for (final build in [9, 10]) {
      stableRelease = release('v0.1.0', build);
      expect(await updates.check(AppUpdateChannel.stable), isNull);
    }
    stableRelease = release('v0.1.1-pre.abcdef34', 12, preview: true);
    expect(await updates.check(AppUpdateChannel.stable), isNull);
    stableRelease = {
      ...release('v1.0.0', 5),
      'assets': [
        {
          'name': 'eizhu-mobile-android-v1.0.0.apk',
          'state': 'uploaded',
          'size': 100,
        },
      ],
    };
    expect(await updates.check(AppUpdateChannel.stable), isNull);
  });

  test('无 Release 时无可用更新，服务失败可重试', () async {
    status = 404;
    expect(await updates.check(AppUpdateChannel.stable), isNull);
    status = 503;
    await expectLater(
      updates.check(AppUpdateChannel.stable),
      throwsA(isA<DioException>()),
    );
    status = 200;
    expect(await updates.check(AppUpdateChannel.stable), isNotNull);
  });

  testWidgets('自动检查读取已保存的通道，并各自遵守检查间隔', (tester) async {
    SharedPreferences.setMockInitialValues({'app.updateChannel': 'preview'});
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
    expect(requests, ['/repos/AfterYuWei/eizhu-mobile/releases']);
    expect(find.text('发现新版本 0.1.0-pre.abcdef34'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());

    await startApp();
    expect(requests, hasLength(1));
    expect(find.text('发现新版本 0.1.0-pre.abcdef34'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app.updateChannel', 'stable');
    await startApp();
    expect(requests.last, '/repos/AfterYuWei/eizhu-mobile/releases/latest');
    expect(find.text('发现新版本 0.1.0'), findsOneWidget);
  });

  testWidgets('关于页可以选择并保存预发布通道，检查并打开对应 APK', (tester) async {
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

    final container = ProviderContainer(
      overrides: [appUpdatesProvider.overrideWithValue(updates)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: EizhuTheme.light(), home: const AboutPage()),
      ),
    );
    expect(find.text('正式版'), findsOneWidget);
    await tester.tap(find.text('正式版'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('预发布').last);
    await tester.pumpAndSettle();
    expect(
      container.read(appSettingsProvider).updateChannel,
      AppUpdateChannel.preview,
    );
    expect(
      (await SharedPreferences.getInstance()).getString('app.updateChannel'),
      'preview',
    );

    await tester.tap(find.text('检查更新'));
    await tester.pumpAndSettle();
    expect(find.text('发现新版本 0.1.0-pre.abcdef34'), findsOneWidget);
    await tester.tap(find.text('下载 APK'));
    await tester.pumpAndSettle();
    expect(opened?.method, 'openDownload');
    expect(
      opened?.arguments,
      endsWith(
        '/v0.1.0-pre.abcdef34/eizhu-mobile-android-v0.1.0-pre.abcdef34.apk',
      ),
    );
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));
}

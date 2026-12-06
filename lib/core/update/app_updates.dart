import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

const _repository = 'AfterYuWei/eizhu-mobile';
final _stableTag = RegExp(r'^v[0-9]+\.[0-9]+\.[0-9]+$');
final _previewTag = RegExp(r'^v[0-9]+\.[0-9]+\.[0-9]+-pre\.[0-9a-f]{8}$');
final _androidBuild = RegExp(r'^Android build ([1-9][0-9]*)$');

enum AppUpdateChannel {
  stable('正式版'),
  preview('预发布');

  const AppUpdateChannel(this.label);

  final String label;
}

class AppUpdate {
  const AppUpdate({required this.version, required this.downloadUrl});

  final String version;
  final Uri downloadUrl;
}

final appUpdatesProvider = Provider<AppUpdates>((ref) {
  final client = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
    ),
  );
  ref.onDispose(() => client.close(force: true));
  return AppUpdates(client);
});

class AppUpdates {
  AppUpdates(this._client);

  final Dio _client;
  final _pending = <AppUpdateChannel, Future<AppUpdate?>>{};

  Future<AppUpdate?> check(AppUpdateChannel channel) => _pending.putIfAbsent(
    channel,
    () => _fetch(channel).whenComplete(() {
      _pending.remove(channel);
    }),
  );

  Future<AppUpdate?> _fetch(AppUpdateChannel channel) async {
    final package = await PackageInfo.fromPlatform();
    final currentBuild = int.tryParse(package.buildNumber);
    if (currentBuild == null || currentBuild < 1) {
      throw const FormatException('Invalid Android build number');
    }

    final preview = channel == AppUpdateChannel.preview;
    final response = await _client.get<Object?>(
      'https://api.github.com/repos/$_repository/releases${preview ? '' : '/latest'}',
      queryParameters: preview ? {'per_page': 50} : null,
      options: Options(
        headers: {'Accept': 'application/vnd.github+json'},
        validateStatus: (status) => status == 200 || status == 404,
      ),
    );
    if (response.statusCode == 404) return null;

    final Object? data = response.data;
    final List<Object?> releases;
    if (preview && data is List<Object?>) {
      releases = data;
    } else if (!preview && data is Map<String, dynamic>) {
      releases = [data];
    } else {
      throw const FormatException('Invalid GitHub release response');
    }

    AppUpdate? update;
    var newestBuild = currentBuild;
    final tagPattern = preview ? _previewTag : _stableTag;
    for (final release in releases.whereType<Map<String, dynamic>>()) {
      if (release['draft'] != false || release['prerelease'] != preview) {
        continue;
      }
      final tag = release['tag_name'];
      final assets = release['assets'];
      if (tag is! String ||
          !tagPattern.hasMatch(tag) ||
          assets is! List<Object?>) {
        continue;
      }

      final filename = 'eizhu-mobile-android-$tag.apk';
      for (final asset in assets.whereType<Map<String, dynamic>>()) {
        final size = asset['size'];
        final label = asset['label'];
        if (asset['name'] != filename ||
            asset['state'] != 'uploaded' ||
            size is! int ||
            size <= 0 ||
            label is! String) {
          continue;
        }
        final match = _androidBuild.firstMatch(label);
        if (match == null) continue;
        final build = int.tryParse(match[1]!);
        if (build == null || build <= newestBuild) continue;

        newestBuild = build;
        update = AppUpdate(
          version: tag.substring(1),
          downloadUrl: Uri.https(
            'github.com',
            '/$_repository/releases/download/$tag/$filename',
          ),
        );
      }
    }
    return update;
  }
}

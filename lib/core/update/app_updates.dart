import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

const _repository = 'AfterYuWei/eizhu-mobile';
final _versionPattern = RegExp(r'^([0-9]+)\.([0-9]+)\.([0-9]+)$');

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
  Future<AppUpdate?>? _pending;

  Future<AppUpdate?> check() => _pending ??= _fetch().whenComplete(() {
    _pending = null;
  });

  Future<AppUpdate?> _fetch() async {
    final package = await PackageInfo.fromPlatform();
    final current = _versionPattern.firstMatch(package.version);
    if (current == null) throw const FormatException('Invalid app version');

    final response = await _client.get<Object?>(
      'https://api.github.com/repos/$_repository/releases/latest',
      options: Options(
        headers: {'Accept': 'application/vnd.github+json'},
        validateStatus: (status) => status == 200 || status == 404,
      ),
    );
    if (response.statusCode == 404) return null;

    final release = response.data;
    if (release is! Map<String, dynamic>) {
      throw const FormatException('Invalid GitHub release');
    }
    if (release['draft'] == true || release['prerelease'] == true) return null;

    final tag = release['tag_name'];
    final assets = release['assets'];
    if (tag is! String || !tag.startsWith('v') || assets is! List<Object?>) {
      throw const FormatException('Invalid GitHub release');
    }
    final version = tag.substring(1);
    final latest = _versionPattern.firstMatch(version);
    if (latest == null) throw const FormatException('Invalid release version');

    var comparison = 0;
    for (var index = 1; index <= 3 && comparison == 0; index++) {
      comparison = int.parse(latest[index]!)
          .compareTo(int.parse(current[index]!));
    }
    if (comparison <= 0) return null;

    final filename = 'eizhu-mobile-android-$tag.apk';
    final hasApk = assets.whereType<Map<String, dynamic>>().any((asset) {
      final size = asset['size'];
      return asset['name'] == filename &&
          asset['state'] == 'uploaded' &&
          size is int &&
          size > 0;
    });
    if (!hasApk) return null;

    return AppUpdate(
      version: version,
      downloadUrl: Uri.https(
        'github.com',
        '/$_repository/releases/download/$tag/$filename',
      ),
    );
  }
}

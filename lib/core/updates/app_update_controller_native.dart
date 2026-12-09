import 'dart:async';
import 'dart:convert';
import 'dart:io';


import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_update_info.dart';

class AppUpdateController extends ChangeNotifier {
  static const _releaseUrl = 'https://api.github.com/repos/adityapandit-bit/new.shikhar-/releases/latest';
  static const _channel = MethodChannel('shikhar/app_update');
  static const _cacheKey = 'shikhar_cached_update';
  static const _lastCheckKey = 'shikhar_update_last_check';
  static const _dismissedVersionKey = 'shikhar_update_dismissed_version';
  static const _dismissedAtKey = 'shikhar_update_dismissed_at';

  AppUpdateInfo? availableUpdate;
  bool isChecking = false;
  bool isDownloading = false;
  bool isInstalling = false;
  bool isReady = false;
  bool isDismissed = false;
  double downloadProgress = 0;
  String currentVersion = '';
  String? error;
  String? _downloadedPath;

  bool get isSupported => Platform.isAndroid;
  bool get canPrompt => isSupported && availableUpdate != null && !isDismissed;

  Future<void> init() async {
    if (!isSupported) return;
    final package = await PackageInfo.fromPlatform();
    currentVersion = package.version;
    await _loadCachedUpdate();
    notifyListeners();
    unawaited(checkForUpdate());
  }

  Future<void> _loadCachedUpdate() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_cacheKey);
    if (raw == null) return;
    try {
      final update = AppUpdateInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (isNewerVersion(update.version, currentVersion)) {
        availableUpdate = update;
        final dismissedAt = DateTime.fromMillisecondsSinceEpoch(preferences.getInt(_dismissedAtKey) ?? 0);
        isDismissed = preferences.getString(_dismissedVersionKey) == update.version &&
            DateTime.now().difference(dismissedAt) < const Duration(days: 3);
      }
    } catch (exception) {
      await preferences.remove(_cacheKey);
    }
  }

  Future<void> checkForUpdate({bool force = false}) async {
    if (!isSupported || isChecking) return;
    final preferences = await SharedPreferences.getInstance();
    final lastCheck = preferences.getInt(_lastCheckKey) ?? 0;
    if (!force && DateTime.now().millisecondsSinceEpoch - lastCheck < const Duration(hours: 6).inMilliseconds) {
      return;
    }
    isChecking = true;
    error = null;
    notifyListeners();
    final client = http.Client();
    try {
      final response = await client.get(
        Uri.parse(_releaseUrl),
        headers: {'Accept': 'application/vnd.github+json', 'User-Agent': 'SHIKHAR-App'},
      ).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw const _UpdateException('Update service is unavailable right now.');
      }
      final release = jsonDecode(response.body) as Map<String, dynamic>;
      final version = (release['tag_name'] as String? ?? '').replaceFirst(RegExp(r'^[vV]'), '');
      final assets = release['assets'] as List<dynamic>? ?? const [];
      final apk = assets.whereType<Map<String, dynamic>>().firstWhere(
            (asset) => asset['name'] == 'app-release.apk',
            orElse: () => const {},
          );
      final downloadUrl = apk['browser_download_url'] as String?;
      if (version.isNotEmpty && downloadUrl != null && isNewerVersion(version, currentVersion)) {
        availableUpdate = AppUpdateInfo(
          version: version,
          downloadUrl: downloadUrl,
          releaseNotes: release['body'] as String? ?? '',
          sizeBytes: (apk['size'] as num?)?.toInt() ?? 0,
        );
        isDismissed = preferences.getString(_dismissedVersionKey) == version &&
            DateTime.now().millisecondsSinceEpoch - (preferences.getInt(_dismissedAtKey) ?? 0) < const Duration(days: 3).inMilliseconds;
        await preferences.setString(_cacheKey, jsonEncode(availableUpdate!.toJson()));
      } else {
        availableUpdate = null;
        isReady = false;
        _downloadedPath = null;
        await preferences.remove(_cacheKey);
      }
      await preferences.setInt(_lastCheckKey, DateTime.now().millisecondsSinceEpoch);
    } catch (exception) {
      error = exception is _UpdateException ? exception.message : 'Could not check for updates. Please try again.';
    } finally {
      client.close();
      isChecking = false;
      notifyListeners();
    }
  }

  Future<bool> downloadAndInstall() async {
    final update = availableUpdate;
    if (!isSupported || update == null || isDownloading || isInstalling) return false;
    error = null;
    try {
      if (!isReady || _downloadedPath == null || !await File(_downloadedPath!).exists()) {
        await _download(update);
      }
      return await _installApk();
    } catch (exception) {
      error = 'Update download failed. Check your connection and try again.';
      isDownloading = false;
      isInstalling = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _download(AppUpdateInfo update) async {
    isDownloading = true;
    isReady = false;
    downloadProgress = 0;
    notifyListeners();
    final external = await getExternalStorageDirectory();
    final directory = external ?? await getTemporaryDirectory();
    await directory.create(recursive: true);
    final updatesDirectory = Directory('${directory.path}/shikhar-updates');
    await updatesDirectory.create(recursive: true);
    final file = File('${updatesDirectory.path}/shikhar-${update.version}.apk');
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(update.downloadUrl))..headers['User-Agent'] = 'SHIKHAR-App';
      final response = await client.send(request);
      if (response.statusCode != 200) {
        throw const _UpdateException('Could not download the update.');
      }
      final total = response.contentLength ?? update.sizeBytes;
      var received = 0;
      final sink = file.openWrite();
      try {
        await for (final chunk in response.stream) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) {
            final progress = received / total;
            if ((progress - downloadProgress).abs() >= 0.02 || progress >= 1) {
              downloadProgress = progress;
              notifyListeners();
            }
          }
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      _downloadedPath = file.path;
      isReady = true;
      downloadProgress = 1;
    } finally {
      client.close();
      isDownloading = false;
      notifyListeners();
    }
  }

  Future<bool> _installApk() async {
    final path = _downloadedPath;
    if (path == null) return false;
    isInstalling = true;
    notifyListeners();
    try {
      final allowed = await _channel.invokeMethod<bool>('canInstallPackages') ?? true;
      if (!allowed) {
        await _channel.invokeMethod<void>('openInstallSettings');
        error = 'Allow SHIKHAR to install apps, then tap Update again.';
        return false;
      }
      final started = await _channel.invokeMethod<bool>('installApk', {'path': path}) ?? false;
      if (!started) error = 'Could not open the Android installer. Please try again.';
      return started;
    } on PlatformException catch (exception) {
      error = exception.message ?? 'Could not install the update.';
      return false;
    } finally {
      isInstalling = false;
      notifyListeners();
    }
  }

  void dismiss() {
    final update = availableUpdate;
    if (update == null) return;
    isDismissed = true;
    SharedPreferences.getInstance().then((preferences) {
      preferences.setString(_dismissedVersionKey, update.version);
      preferences.setInt(_dismissedAtKey, DateTime.now().millisecondsSinceEpoch);
    });
    notifyListeners();
  }

  void showAgain() {
    isDismissed = false;
    notifyListeners();
  }
}

class _UpdateException implements Exception {
  const _UpdateException(this.message);

  final String message;
}

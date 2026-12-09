class AppUpdateInfo {
  const AppUpdateInfo({
    required this.version,
    required this.downloadUrl,
    required this.releaseNotes,
    this.sizeBytes = 0,
  });

  final String version;
  final String downloadUrl;
  final String releaseNotes;
  final int sizeBytes;

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) => AppUpdateInfo(
        version: json['version'] as String,
        downloadUrl: json['download_url'] as String,
        releaseNotes: json['release_notes'] as String? ?? '',
        sizeBytes: (json['size_bytes'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'version': version,
        'download_url': downloadUrl,
        'release_notes': releaseNotes,
        'size_bytes': sizeBytes,
      };
}

String versionFromReleaseTag(String tag) => tag.replaceFirst(RegExp(r'^[vV]'), '');

String apkDownloadUrlForTag(String tag) =>
    'https://github.com/adityapandit-bit/new.shikhar-/releases/download/$tag/app-release.apk';

bool isNewerVersion(String latest, String current) {
  List<int> parts(String value) => value
      .replaceFirst(RegExp(r'^[vV]'), '')
      .split('+')
      .first
      .split('.')
      .map((part) => int.tryParse(part.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
      .toList();
  final left = parts(latest);
  final right = parts(current);
  final length = left.length > right.length ? left.length : right.length;
  for (var index = 0; index < length; index++) {
    final a = index < left.length ? left[index] : 0;
    final b = index < right.length ? right[index] : 0;
    if (a != b) return a > b;
  }
  return false;
}

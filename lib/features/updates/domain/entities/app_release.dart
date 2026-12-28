import 'semantic_version.dart';

class AppRelease {
  const AppRelease({
    required this.tagName,
    required this.version,
    required this.name,
    required this.notes,
    required this.htmlUrl,
    required this.publishedAt,
    this.apkFileName,
    this.apkDownloadUrl,
    this.apkSizeBytes,
    this.sha256,
    this.isPreRelease = false,
  });

  final String tagName;
  final SemanticVersion version;
  final String name;
  final String notes;
  final String htmlUrl;
  final String? apkFileName;
  final String? apkDownloadUrl;
  final int? apkSizeBytes;
  final String? sha256;
  final DateTime? publishedAt;
  final bool isPreRelease;

  bool get hasApkAsset =>
      apkDownloadUrl != null &&
      apkDownloadUrl!.isNotEmpty &&
      apkFileName != null &&
      apkFileName!.isNotEmpty;

  /// Prefers direct APK download link when attached to the release,
  /// otherwise falls back to the GitHub Release page URL.
  String get preferredDownloadUrl =>
      (apkDownloadUrl != null && apkDownloadUrl!.isNotEmpty)
          ? apkDownloadUrl!
          : htmlUrl;
}

import 'semantic_version.dart';

class AppRelease {
  const AppRelease({
    required this.tagName,
    required this.version,
    required this.name,
    required this.notes,
    required this.htmlUrl,
    required this.publishedAt,
    this.apkDownloadUrl,
    this.isPreRelease = false,
  });

  final String tagName;
  final SemanticVersion version;
  final String name;
  final String notes;
  final String htmlUrl;
  final String? apkDownloadUrl;
  final DateTime? publishedAt;
  final bool isPreRelease;

  /// Prefers direct APK download link when attached to the release,
  /// otherwise falls back to the GitHub Release page URL.
  String get preferredDownloadUrl =>
      (apkDownloadUrl != null && apkDownloadUrl!.isNotEmpty)
          ? apkDownloadUrl!
          : htmlUrl;
}

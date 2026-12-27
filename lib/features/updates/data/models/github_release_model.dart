import '../../domain/entities/app_release.dart';
import '../../domain/entities/semantic_version.dart';

class GitHubReleaseModel {
  const GitHubReleaseModel({
    required this.tagName,
    required this.name,
    required this.body,
    required this.htmlUrl,
    required this.publishedAt,
    required this.isPreRelease,
    this.apkDownloadUrl,
  });

  final String tagName;
  final String name;
  final String body;
  final String htmlUrl;
  final DateTime? publishedAt;
  final bool isPreRelease;
  final String? apkDownloadUrl;

  factory GitHubReleaseModel.fromJson(Map<String, dynamic> json) {
    final assets = json['assets'] as List<dynamic>? ?? const [];
    String? apkUrl;
    for (final rawAsset in assets) {
      if (rawAsset is Map<String, dynamic>) {
        final name = (rawAsset['name'] as String? ?? '').toLowerCase();
        final url = rawAsset['browser_download_url'] as String?;
        if (name.endsWith('.apk') && url != null && url.isNotEmpty) {
          apkUrl = url;
          break;
        }
      }
    }

    final publishedRaw = json['published_at'] as String?;
    return GitHubReleaseModel(
      tagName: json['tag_name'] as String? ?? '',
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? (json['name'] as String).trim()
          : (json['tag_name'] as String? ?? 'Nueva versión'),
      body: (json['body'] as String? ?? '').trim(),
      htmlUrl: json['html_url'] as String? ?? '',
      publishedAt: publishedRaw != null ? DateTime.tryParse(publishedRaw) : null,
      isPreRelease: json['prerelease'] as bool? ?? false,
      apkDownloadUrl: apkUrl,
    );
  }

  AppRelease? toEntity() {
    final parsed = SemanticVersion.tryParse(tagName);
    if (parsed == null) return null;
    return AppRelease(
      tagName: tagName,
      version: parsed,
      name: name,
      notes: body,
      htmlUrl: htmlUrl,
      apkDownloadUrl: apkDownloadUrl,
      publishedAt: publishedAt,
      isPreRelease: isPreRelease,
    );
  }
}

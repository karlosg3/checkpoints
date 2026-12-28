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
    this.versionNameOverride,
    this.versionCode,
    this.apkFileName,
    this.apkDownloadUrl,
    this.apkSizeBytes,
    this.sha256,
    this.manifestUrl,
    this.checksumsUrl,
  });

  final String tagName;
  final String name;
  final String body;
  final String htmlUrl;
  final DateTime? publishedAt;
  final bool isPreRelease;
  final String? versionNameOverride;
  final int? versionCode;
  final String? apkFileName;
  final String? apkDownloadUrl;
  final int? apkSizeBytes;
  final String? sha256;
  final String? manifestUrl;
  final String? checksumsUrl;

  static final RegExp _sha256Pattern = RegExp(r'^[a-fA-F0-9]{64}$');

  static bool isValidSha256(String? value) =>
      value != null && _sha256Pattern.hasMatch(value.trim());

  factory GitHubReleaseModel.fromJson(Map<String, dynamic> json) {
    final assets = (json['assets'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();

    String? apkName;
    String? apkUrl;
    int? apkSize;
    String? manifestUrl;
    String? checksumsUrl;

    for (final asset in assets) {
      final rawName = (asset['name'] as String? ?? '').trim();
      final lower = rawName.toLowerCase();
      final url = (asset['browser_download_url'] as String?)?.trim();
      if (url == null || url.isEmpty) continue;

      if (lower.endsWith('.apk') && apkUrl == null) {
        apkName = rawName;
        apkUrl = url;
        apkSize = (asset['size'] as num?)?.toInt();
      } else if (lower == 'update.json') {
        manifestUrl = url;
      } else if (lower.endsWith('.sha256') && checksumsUrl == null) {
        checksumsUrl = url;
      }
    }

    final publishedRaw = json['published_at'] as String?;
    return GitHubReleaseModel(
      tagName: (json['tag_name'] as String? ?? '').trim(),
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? (json['name'] as String).trim()
          : (json['tag_name'] as String? ?? 'Nueva versión'),
      body: (json['body'] as String? ?? '').trim(),
      htmlUrl: (json['html_url'] as String? ?? '').trim(),
      publishedAt: publishedRaw != null ? DateTime.tryParse(publishedRaw) : null,
      isPreRelease: json['prerelease'] as bool? ?? false,
      apkFileName: apkName,
      apkDownloadUrl: apkUrl,
      apkSizeBytes: apkSize,
      manifestUrl: manifestUrl,
      checksumsUrl: checksumsUrl,
    );
  }

  GitHubReleaseModel withManifest({
    String? versionName,
    int? versionCode,
    int? size,
    String? sha256,
    String? notes,
  }) {
    return GitHubReleaseModel(
      tagName: tagName,
      name: name,
      body: body.isNotEmpty ? body : (notes ?? ''),
      htmlUrl: htmlUrl,
      publishedAt: publishedAt,
      isPreRelease: isPreRelease,
      versionNameOverride: versionName ?? versionNameOverride,
      versionCode: versionCode ?? this.versionCode,
      apkFileName: apkFileName,
      apkDownloadUrl: apkDownloadUrl,
      apkSizeBytes: size ?? apkSizeBytes,
      sha256: isValidSha256(sha256) ? sha256!.trim().toLowerCase() : this.sha256,
      manifestUrl: manifestUrl,
      checksumsUrl: checksumsUrl,
    );
  }

  /// Parses a standard `sha256sum` text file (`<64-hex>  <filename>`) to
  /// extract the APK checksum when `update.json` is not present.
  static String? parseSha256ForAsset(String content, String? apkFileName) {
    final target = apkFileName?.toLowerCase();
    for (final rawLine in content.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final parts = line.split(RegExp(r'\s+'));
      if (parts.isEmpty) continue;
      final hash = parts.first.toLowerCase();
      if (!isValidSha256(hash)) continue;
      if (target == null || parts.length == 1) return hash;
      final name = parts.last.replaceFirst('*', '').toLowerCase();
      if (name == target || name.endsWith('.apk')) return hash;
    }
    return null;
  }

  AppRelease? toEntity() {
    final baseSource = (versionNameOverride != null &&
            versionNameOverride!.trim().isNotEmpty)
        ? versionNameOverride!.trim()
        : tagName;
    final parsed = SemanticVersion.tryParse(
      baseSource,
      buildNumberOverride: versionCode,
    );
    if (parsed == null) return null;
    return AppRelease(
      tagName: tagName,
      version: parsed,
      name: name,
      notes: body,
      htmlUrl: htmlUrl,
      apkFileName: apkFileName,
      apkDownloadUrl: apkDownloadUrl,
      apkSizeBytes: apkSizeBytes,
      sha256: sha256,
      publishedAt: publishedAt,
      isPreRelease: isPreRelease,
    );
  }
}

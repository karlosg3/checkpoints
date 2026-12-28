import '../entities/app_release.dart';
import '../entities/semantic_version.dart';
import '../entities/update_check_result.dart';

typedef DownloadProgressCallback = void Function(
  double? progress,
  int receivedBytes,
  int? totalBytes,
);

abstract interface class UpdateRepository {
  bool get supportsInAppInstall;

  Future<SemanticVersion> getCurrentVersion();

  /// Returns the latest published release from GitHub, or `null` if the
  /// repository has not published any releases yet (HTTP 404).
  Future<AppRelease?> fetchLatestRelease();

  /// Removes stale `.apk` / `.part` files left in `cacheDir/updates/`.
  Future<void> cleanupCachedUpdates();

  /// Streams the APK into app-private cache, verifies size & SHA-256 (reusing
  /// valid cache if already downloaded), and returns the local file path.
  Future<String> downloadAndVerifyApk(
    AppRelease release, {
    DownloadProgressCallback? onProgress,
    void Function()? onVerifying,
    UpdateCancelToken? cancelToken,
  });

  Future<bool> canInstallPackages();
  Future<void> openInstallPermissionSettings();
  Future<void> installApk(String filePath);
}

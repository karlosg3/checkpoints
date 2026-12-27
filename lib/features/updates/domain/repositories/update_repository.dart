import '../entities/app_release.dart';
import '../entities/semantic_version.dart';

abstract interface class UpdateRepository {
  Future<SemanticVersion> getCurrentVersion();

  /// Returns the latest published release from GitHub, or `null` if the
  /// repository has not published any releases yet (HTTP 404).
  Future<AppRelease?> fetchLatestRelease();
}

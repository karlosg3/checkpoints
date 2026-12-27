import 'app_release.dart';
import 'semantic_version.dart';

enum UpdateCheckStatus {
  idle,
  upToDate,
  updateAvailable,
  noReleasesYet,
  error,
}

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.status,
    required this.currentVersion,
    required this.checkedAt,
    this.latestRelease,
    this.errorMessage,
  });

  final UpdateCheckStatus status;
  final SemanticVersion currentVersion;
  final DateTime checkedAt;
  final AppRelease? latestRelease;
  final String? errorMessage;

  bool get hasUpdate =>
      status == UpdateCheckStatus.updateAvailable && latestRelease != null;
}

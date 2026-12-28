import 'app_release.dart';
import 'semantic_version.dart';

enum UpdateCheckStatus {
  idle,
  upToDate,
  updateAvailable,
  noReleasesYet,
  error,
}

enum UpdateInstallStage {
  idle,
  downloading,
  verifying,
  needsPermission,
  readyToInstall,
  failed,
}

/// Cooperative cancellation handle for in-app APK streaming downloads.
class UpdateCancelToken {
  bool _cancelled = false;
  void Function()? _onCancel;

  bool get isCancelled => _cancelled;

  void attach(void Function() onCancel) {
    if (_cancelled) {
      onCancel();
    } else {
      _onCancel = onCancel;
    }
  }

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _onCancel?.call();
    _onCancel = null;
  }
}

class UpdateCancelledException implements Exception {
  const UpdateCancelledException();

  @override
  String toString() => 'Descarga cancelada por el usuario.';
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

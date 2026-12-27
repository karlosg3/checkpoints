import '../entities/update_check_result.dart';
import '../repositories/update_repository.dart';

class CheckForUpdatesUseCase {
  CheckForUpdatesUseCase(this._repository);

  final UpdateRepository _repository;

  Future<UpdateCheckResult> call() async {
    final current = await _repository.getCurrentVersion();
    final now = DateTime.now();

    try {
      final latest = await _repository.fetchLatestRelease();
      if (latest == null) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.noReleasesYet,
          currentVersion: current,
          checkedAt: now,
        );
      }

      if (latest.version.isNewerThan(current)) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.updateAvailable,
          currentVersion: current,
          latestRelease: latest,
          checkedAt: now,
        );
      }

      return UpdateCheckResult(
        status: UpdateCheckStatus.upToDate,
        currentVersion: current,
        latestRelease: latest,
        checkedAt: now,
      );
    } catch (e) {
      return UpdateCheckResult(
        status: UpdateCheckStatus.error,
        currentVersion: current,
        checkedAt: now,
        errorMessage: 'No se pudo consultar GitHub Releases. Verifica tu conexión.',
      );
    }
  }
}

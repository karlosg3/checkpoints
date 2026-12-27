import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../../core/constants/app_constants.dart';
import '../../data/datasources/github_releases_datasource.dart';
import '../../data/repositories/update_repository_impl.dart';
import '../../domain/entities/semantic_version.dart';
import '../../domain/entities/update_check_result.dart';
import '../../domain/repositories/update_repository.dart';
import '../../domain/usecases/check_for_updates_usecase.dart';

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final githubReleasesDataSourceProvider =
    Provider<GitHubReleasesDataSource>((ref) {
  return HttpGitHubReleasesDataSource(ref.watch(httpClientProvider));
});

final updateRepositoryProvider = Provider<UpdateRepository>((ref) {
  return UpdateRepositoryImpl(ref.watch(githubReleasesDataSourceProvider));
});

final checkForUpdatesUseCaseProvider = Provider<CheckForUpdatesUseCase>((ref) {
  return CheckForUpdatesUseCase(ref.watch(updateRepositoryProvider));
});

class UpdateState {
  const UpdateState({
    required this.isChecking,
    required this.currentVersion,
    required this.bannerDismissed,
    required this.hasCheckedSilently,
    this.result,
  });

  final bool isChecking;
  final SemanticVersion currentVersion;
  final bool bannerDismissed;
  final bool hasCheckedSilently;
  final UpdateCheckResult? result;

  bool get showBanner =>
      !bannerDismissed && (result?.hasUpdate ?? false);

  UpdateState copyWith({
    bool? isChecking,
    SemanticVersion? currentVersion,
    bool? bannerDismissed,
    bool? hasCheckedSilently,
    UpdateCheckResult? result,
  }) {
    return UpdateState(
      isChecking: isChecking ?? this.isChecking,
      currentVersion: currentVersion ?? this.currentVersion,
      bannerDismissed: bannerDismissed ?? this.bannerDismissed,
      hasCheckedSilently: hasCheckedSilently ?? this.hasCheckedSilently,
      result: result ?? this.result,
    );
  }
}

class UpdateNotifier extends Notifier<UpdateState> {
  @override
  UpdateState build() {
    final fallback =
        SemanticVersion.tryParse(AppConstants.fallbackAppVersion) ??
            const SemanticVersion(major: 1, minor: 0, patch: 0);
    _loadCurrentVersion();
    return UpdateState(
      isChecking: false,
      currentVersion: fallback,
      bannerDismissed: false,
      hasCheckedSilently: false,
    );
  }

  Future<void> _loadCurrentVersion() async {
    final repo = ref.read(updateRepositoryProvider);
    final current = await repo.getCurrentVersion();
    if (ref.mounted) {
      state = state.copyWith(currentVersion: current);
    }
  }

  /// Runs a non-intrusive background check once per app session.
  Future<void> checkSilentlyOnce() async {
    if (state.hasCheckedSilently || state.isChecking) return;
    state = state.copyWith(hasCheckedSilently: true);
    await _runCheck(resetBanner: false);
  }

  /// Triggered manually by the user from Settings -> Actualizaciones.
  Future<UpdateCheckResult> checkNow() async {
    return _runCheck(resetBanner: true);
  }

  void dismissBanner() {
    state = state.copyWith(bannerDismissed: true);
  }

  Future<UpdateCheckResult> _runCheck({required bool resetBanner}) async {
    state = state.copyWith(
      isChecking: true,
      bannerDismissed: resetBanner ? false : state.bannerDismissed,
    );

    final useCase = ref.read(checkForUpdatesUseCaseProvider);
    final result = await useCase();

    if (ref.mounted) {
      state = state.copyWith(
        isChecking: false,
        currentVersion: result.currentVersion,
        result: result,
      );
    }
    return result;
  }
}

final updateProvider = NotifierProvider<UpdateNotifier, UpdateState>(
  UpdateNotifier.new,
);

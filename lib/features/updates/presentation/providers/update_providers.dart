import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../data/datasources/android_updater_platform.dart';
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

final androidUpdaterPlatformProvider = Provider<AndroidUpdaterPlatform>((ref) {
  return const MethodChannelAndroidUpdaterPlatform();
});

final githubReleasesDataSourceProvider =
    Provider<GitHubReleasesDataSource>((ref) {
  return HttpGitHubReleasesDataSource(ref.watch(httpClientProvider));
});

final updateRepositoryProvider = Provider<UpdateRepository>((ref) {
  return UpdateRepositoryImpl(
    ref.watch(githubReleasesDataSourceProvider),
    platform: ref.watch(androidUpdaterPlatformProvider),
  );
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
    required this.supportsInAppInstall,
    this.result,
    this.installStage = UpdateInstallStage.idle,
    this.downloadProgress,
    this.downloadedBytes = 0,
    this.totalBytes,
    this.downloadedApkPath,
    this.installErrorMessage,
  });

  final bool isChecking;
  final SemanticVersion currentVersion;
  final bool bannerDismissed;
  final bool hasCheckedSilently;
  final bool supportsInAppInstall;
  final UpdateCheckResult? result;
  final UpdateInstallStage installStage;
  final double? downloadProgress;
  final int downloadedBytes;
  final int? totalBytes;
  final String? downloadedApkPath;
  final String? installErrorMessage;

  bool get showBanner => !bannerDismissed && (result?.hasUpdate ?? false);

  bool get isBusyInstall =>
      installStage == UpdateInstallStage.downloading ||
      installStage == UpdateInstallStage.verifying;

  UpdateState copyWith({
    bool? isChecking,
    SemanticVersion? currentVersion,
    bool? bannerDismissed,
    bool? hasCheckedSilently,
    bool? supportsInAppInstall,
    UpdateCheckResult? result,
    UpdateInstallStage? installStage,
    double? downloadProgress,
    bool clearDownloadProgress = false,
    int? downloadedBytes,
    int? totalBytes,
    bool clearTotalBytes = false,
    String? downloadedApkPath,
    bool clearDownloadedApkPath = false,
    String? installErrorMessage,
    bool clearInstallError = false,
  }) {
    return UpdateState(
      isChecking: isChecking ?? this.isChecking,
      currentVersion: currentVersion ?? this.currentVersion,
      bannerDismissed: bannerDismissed ?? this.bannerDismissed,
      hasCheckedSilently: hasCheckedSilently ?? this.hasCheckedSilently,
      supportsInAppInstall: supportsInAppInstall ?? this.supportsInAppInstall,
      result: result ?? this.result,
      installStage: installStage ?? this.installStage,
      downloadProgress: clearDownloadProgress
          ? null
          : (downloadProgress ?? this.downloadProgress),
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      totalBytes: clearTotalBytes ? null : (totalBytes ?? this.totalBytes),
      downloadedApkPath: clearDownloadedApkPath
          ? null
          : (downloadedApkPath ?? this.downloadedApkPath),
      installErrorMessage: clearInstallError
          ? null
          : (installErrorMessage ?? this.installErrorMessage),
    );
  }
}

class UpdateNotifier extends Notifier<UpdateState> {
  static const Duration _resumeThrottle = Duration(minutes: 15);

  DateTime? _lastCheckedAt;
  UpdateCancelToken? _activeCancelToken;

  @override
  UpdateState build() {
    final repo = ref.watch(updateRepositoryProvider);
    final fallback =
        SemanticVersion.tryParse(AppConstants.fallbackAppVersion) ??
            const SemanticVersion(major: 1, minor: 0, patch: 0);

    // Re-check gently when app resumes after 15 minutes (or finish install
    // cleanly when returning from Android unknown-sources permission settings).
    final lifecycle = AppLifecycleListener(
      onResume: _handleAppResume,
    );
    ref.onDispose(() {
      _activeCancelToken?.cancel();
      lifecycle.dispose();
    });

    _bootstrap();
    return UpdateState(
      isChecking: false,
      currentVersion: fallback,
      bannerDismissed: false,
      hasCheckedSilently: false,
      supportsInAppInstall: repo.supportsInAppInstall,
    );
  }

  Future<void> _bootstrap() async {
    final repo = ref.read(updateRepositoryProvider);
    final current = await repo.getCurrentVersion();
    await repo.cleanupCachedUpdates();
    if (ref.mounted) {
      state = state.copyWith(
        currentVersion: current,
        supportsInAppInstall: repo.supportsInAppInstall,
      );
    }
  }

  Future<void> _handleAppResume() async {
    if (!ref.mounted) return;
    // If user just returned from granting Android install permission, launch installer!
    if (state.installStage == UpdateInstallStage.needsPermission &&
        state.downloadedApkPath != null) {
      final repo = ref.read(updateRepositoryProvider);
      if (await repo.canInstallPackages()) {
        if (!ref.mounted) return;
        state = state.copyWith(
          installStage: UpdateInstallStage.readyToInstall,
          clearInstallError: true,
        );
        await repo.installApk(state.downloadedApkPath!);
        return;
      }
    }

    final last = _lastCheckedAt;
    if (last == null || DateTime.now().difference(last) >= _resumeThrottle) {
      if (!state.isBusyInstall && !state.isChecking) {
        await _runCheck(resetBanner: false);
      }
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

  void cancelDownload() {
    _activeCancelToken?.cancel();
  }

  /// Downloads, verifies SHA-256, checks Android install permission, and
  /// launches Android's system package installer in-place.
  Future<void> downloadAndInstall() async {
    final release = state.result?.latestRelease;
    if (release == null || state.isBusyInstall) return;

    final repo = ref.read(updateRepositoryProvider);
    if (!repo.supportsInAppInstall || !release.hasApkAsset) return;

    // If APK is already verified on disk and permission was requested, handle directly.
    if (state.downloadedApkPath != null &&
        (state.installStage == UpdateInstallStage.needsPermission ||
            state.installStage == UpdateInstallStage.readyToInstall)) {
      await _launchOrRequestPermission(repo, state.downloadedApkPath!);
      return;
    }

    final cancelToken = UpdateCancelToken();
    _activeCancelToken = cancelToken;

    state = state.copyWith(
      installStage: UpdateInstallStage.downloading,
      downloadProgress: 0.0,
      downloadedBytes: 0,
      totalBytes: release.apkSizeBytes,
      clearInstallError: true,
    );

    try {
      final apkPath = await repo.downloadAndVerifyApk(
        release,
        cancelToken: cancelToken,
        onProgress: (progress, received, total) {
          if (!ref.mounted) return;
          state = state.copyWith(
            downloadProgress: progress,
            downloadedBytes: received,
            totalBytes: total,
          );
        },
        onVerifying: () {
          if (!ref.mounted) return;
          state = state.copyWith(
            installStage: UpdateInstallStage.verifying,
            downloadProgress: 1.0,
          );
        },
      );

      if (!ref.mounted) return;
      state = state.copyWith(
        downloadedApkPath: apkPath,
        installStage: UpdateInstallStage.readyToInstall,
      );
      await _launchOrRequestPermission(repo, apkPath);
    } on UpdateCancelledException {
      if (!ref.mounted) return;
      state = state.copyWith(
        installStage: UpdateInstallStage.idle,
        clearDownloadProgress: true,
        clearInstallError: true,
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        installStage: UpdateInstallStage.failed,
        installErrorMessage: e.toString().replaceFirst('Bad state: ', ''),
      );
    } finally {
      if (identical(_activeCancelToken, cancelToken)) {
        _activeCancelToken = null;
      }
    }
  }

  Future<void> _launchOrRequestPermission(
    UpdateRepository repo,
    String apkPath,
  ) async {
    final canInstall = await repo.canInstallPackages();
    if (!ref.mounted) return;

    if (!canInstall) {
      state = state.copyWith(
        installStage: UpdateInstallStage.needsPermission,
        installErrorMessage:
            'Activa "Instalar apps desconocidas" para Checkpoints y vuelve aquí para terminar la actualización.',
      );
      await repo.openInstallPermissionSettings();
      return;
    }

    await repo.installApk(apkPath);
  }

  Future<UpdateCheckResult> _runCheck({required bool resetBanner}) async {
    state = state.copyWith(
      isChecking: true,
      bannerDismissed: resetBanner ? false : state.bannerDismissed,
    );

    final useCase = ref.read(checkForUpdatesUseCaseProvider);
    final result = await useCase();
    _lastCheckedAt = DateTime.now();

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

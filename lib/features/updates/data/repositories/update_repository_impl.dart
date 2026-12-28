import 'dart:io';

import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/app_release.dart';
import '../../domain/entities/semantic_version.dart';
import '../../domain/entities/update_check_result.dart';
import '../../domain/repositories/update_repository.dart';
import '../datasources/android_updater_platform.dart';
import '../datasources/github_releases_datasource.dart';

typedef VersionReader = Future<SemanticVersion> Function();

class UpdateRepositoryImpl implements UpdateRepository {
  UpdateRepositoryImpl(
    this._dataSource, {
    AndroidUpdaterPlatform? platform,
    this.versionReader,
  }) : _platform = platform ?? const MethodChannelAndroidUpdaterPlatform();

  final GitHubReleasesDataSource _dataSource;
  final AndroidUpdaterPlatform _platform;
  final VersionReader? versionReader;

  @override
  bool get supportsInAppInstall => _platform.isSupported;

  @override
  Future<SemanticVersion> getCurrentVersion() async {
    if (versionReader != null) {
      return versionReader!();
    }

    // Prefer native Android PackageInfo (returns exact versionName + longVersionCode).
    final nativeVersion = await _platform.appVersion();
    if (nativeVersion != null) return nativeVersion;

    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.trim().isNotEmpty) {
        final code = int.tryParse(info.buildNumber.trim());
        final parsed = SemanticVersion.tryParse(
          info.version.trim(),
          buildNumberOverride: code,
        );
        if (parsed != null) return parsed;
      }
    } catch (_) {
      // Fallback for headless tests without platform channel.
    }
    return SemanticVersion.tryParse(AppConstants.fallbackAppVersion)!;
  }

  @override
  Future<AppRelease?> fetchLatestRelease() async {
    final model = await _dataSource.fetchLatestRelease();
    return model?.toEntity();
  }

  @override
  Future<void> cleanupCachedUpdates() => _platform.cleanup();

  @override
  Future<String> downloadAndVerifyApk(
    AppRelease release, {
    DownloadProgressCallback? onProgress,
    void Function()? onVerifying,
    UpdateCancelToken? cancelToken,
  }) async {
    if (!release.hasApkAsset) {
      throw StateError('Este release no incluye un archivo APK descargable.');
    }

    final updatesDirPath = await _platform.updatesDir();
    final safeFileName = _sanitizeFileName(release.apkFileName!);
    final targetFile = File('$updatesDirPath${Platform.pathSeparator}$safeFileName');
    final partFile = File('${targetFile.path}.part');

    // Reuse cached APK if it already exists and passes integrity checks.
    if (await _isValidCachedApk(targetFile, release)) {
      onProgress?.call(1.0, await targetFile.length(), release.apkSizeBytes);
      return targetFile.path;
    }

    if (await partFile.exists()) {
      await partFile.delete();
    }

    try {
      await _dataSource.downloadToFile(
        release.apkDownloadUrl!,
        partFile,
        expectedSizeBytes: release.apkSizeBytes,
        onProgress: onProgress,
        cancelToken: cancelToken,
      );

      if (cancelToken?.isCancelled ?? false) {
        throw const UpdateCancelledException();
      }

      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      await partFile.rename(targetFile.path);

      // Verify exact size and SHA-256 integrity before launching installer.
      onVerifying?.call();
      if (release.apkSizeBytes != null && release.apkSizeBytes! > 0) {
        final actualSize = await targetFile.length();
        if (actualSize != release.apkSizeBytes) {
          await targetFile.delete();
          throw StateError(
            'La descarga llegó incompleta ($actualSize / ${release.apkSizeBytes} bytes).',
          );
        }
      }

      if (release.sha256 != null && release.sha256!.isNotEmpty) {
        final actualHash = await _platform.sha256(targetFile.path);
        if (actualHash.toLowerCase() != release.sha256!.toLowerCase()) {
          await targetFile.delete();
          throw StateError(
            'El archivo descargado no pasó la verificación de integridad SHA-256.',
          );
        }
      }

      return targetFile.path;
    } catch (_) {
      if (await partFile.exists()) {
        await partFile.delete();
      }
      rethrow;
    }
  }

  @override
  Future<bool> canInstallPackages() => _platform.canInstallPackages();

  @override
  Future<void> openInstallPermissionSettings() =>
      _platform.openInstallPermissionSettings();

  @override
  Future<void> installApk(String filePath) => _platform.installApk(filePath);

  Future<bool> _isValidCachedApk(File apk, AppRelease release) async {
    if (!await apk.exists()) return false;
    if (release.apkSizeBytes != null && release.apkSizeBytes! > 0) {
      if (await apk.length() != release.apkSizeBytes) return false;
    }
    if (release.sha256 != null && release.sha256!.isNotEmpty) {
      try {
        final actualHash = await _platform.sha256(apk.path);
        return actualHash.toLowerCase() == release.sha256!.toLowerCase();
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  static String _sanitizeFileName(String raw) {
    final base = raw.split(RegExp(r'[/\\]')).last.trim();
    return base.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  }
}

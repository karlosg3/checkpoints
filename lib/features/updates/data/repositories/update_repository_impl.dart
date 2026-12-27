import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/app_release.dart';
import '../../domain/entities/semantic_version.dart';
import '../../domain/repositories/update_repository.dart';
import '../datasources/github_releases_datasource.dart';

typedef VersionReader = Future<String> Function();

class UpdateRepositoryImpl implements UpdateRepository {
  UpdateRepositoryImpl(
    this._dataSource, {
    VersionReader? versionReader,
  }) : _versionReader = versionReader ?? _defaultVersionReader;

  final GitHubReleasesDataSource _dataSource;
  final VersionReader _versionReader;

  static Future<String> _defaultVersionReader() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.trim().isNotEmpty) {
        return info.version.trim();
      }
    } catch (_) {
      // Fallback when running in headless test environments without platform channel.
    }
    return AppConstants.fallbackAppVersion;
  }

  @override
  Future<SemanticVersion> getCurrentVersion() async {
    final raw = await _versionReader();
    return SemanticVersion.tryParse(raw) ??
        SemanticVersion.tryParse(AppConstants.fallbackAppVersion)!;
  }

  @override
  Future<AppRelease?> fetchLatestRelease() async {
    final model = await _dataSource.fetchLatestRelease();
    return model?.toEntity();
  }
}

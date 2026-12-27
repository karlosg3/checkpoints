import 'dart:convert';

import 'package:checkpoints/features/updates/data/datasources/github_releases_datasource.dart';
import 'package:checkpoints/features/updates/data/repositories/update_repository_impl.dart';
import 'package:checkpoints/features/updates/domain/entities/semantic_version.dart';
import 'package:checkpoints/features/updates/domain/entities/update_check_result.dart';
import 'package:checkpoints/features/updates/domain/usecases/check_for_updates_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('SemanticVersion', () {
    test('parses standard, prefixed, prerelease, and build-numbered versions',
        () {
      final v1 = SemanticVersion.tryParse('1.0.0');
      final v2 = SemanticVersion.tryParse('v1.2.3+14');
      final vPre = SemanticVersion.tryParse('v1.2.3-beta.1');

      expect(v1?.display, 'v1.0.0');
      expect(v2?.display, 'v1.2.3');
      expect(v2?.buildNumber, 14);
      expect(vPre?.isPreRelease, isTrue);
      expect(SemanticVersion.tryParse('not-a-version'), isNull);

      expect(v2!.isNewerThan(v1!), isTrue);
      expect(v2.isNewerThan(vPre!), isTrue);
      expect(vPre.isNewerThan(v1), isTrue);
      expect(v1.isNewerThan(v2), isFalse);
    });
  });

  group('CheckForUpdatesUseCase with GitHub Releases', () {
    test('detects newer release and picks attached APK download URL', () async {
      final mockClient = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://api.github.com/repos/karlosg3/checkpoints/releases/latest',
        );
        return http.Response(
          jsonEncode({
            'tag_name': 'v1.1.0',
            'name': 'Checkpoints v1.1.0',
            'body': '- Nuevas estadísticas mensuales\n- Mejoras de fluidez',
            'html_url':
                'https://github.com/karlosg3/checkpoints/releases/tag/v1.1.0',
            'published_at': '2027-01-15T18:00:00Z',
            'prerelease': false,
            'assets': [
              {
                'name': 'checkpoints-v1.1.0-checksums.sha256',
                'browser_download_url':
                    'https://github.com/karlosg3/checkpoints/releases/download/v1.1.0/checkpoints-v1.1.0-checksums.sha256',
              },
              {
                'name': 'checkpoints-v1.1.0-android.apk',
                'browser_download_url':
                    'https://github.com/karlosg3/checkpoints/releases/download/v1.1.0/checkpoints-v1.1.0-android.apk',
              },
            ],
          }),
          200,
        );
      });

      final repo = UpdateRepositoryImpl(
        HttpGitHubReleasesDataSource(mockClient),
        versionReader: () async => '1.0.0',
      );
      final useCase = CheckForUpdatesUseCase(repo);

      final result = await useCase();
      expect(result.status, UpdateCheckStatus.updateAvailable);
      expect(result.hasUpdate, isTrue);
      expect(result.latestRelease?.version.display, 'v1.1.0');
      expect(
        result.latestRelease?.preferredDownloadUrl,
        endsWith('checkpoints-v1.1.0-android.apk'),
      );
    });

    test('reports upToDate when installed version matches latest release',
        () async {
      final mockClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'tag_name': 'v1.0.0',
            'name': 'Checkpoints v1.0.0',
            'body': 'Initial release',
            'html_url':
                'https://github.com/karlosg3/checkpoints/releases/tag/v1.0.0',
            'assets': [],
          }),
          200,
        ),
      );

      final repo = UpdateRepositoryImpl(
        HttpGitHubReleasesDataSource(mockClient),
        versionReader: () async => '1.0.0',
      );
      final result = await CheckForUpdatesUseCase(repo)();

      expect(result.status, UpdateCheckStatus.upToDate);
      expect(result.hasUpdate, isFalse);
    });

    test('handles HTTP 404 gracefully as noReleasesYet', () async {
      final mockClient = MockClient(
        (_) async => http.Response('{"message":"Not Found"}', 404),
      );
      final repo = UpdateRepositoryImpl(
        HttpGitHubReleasesDataSource(mockClient),
        versionReader: () async => '1.0.0',
      );
      final result = await CheckForUpdatesUseCase(repo)();

      expect(result.status, UpdateCheckStatus.noReleasesYet);
      expect(result.hasUpdate, isFalse);
    });

    test('handles network or server errors gracefully without throwing',
        () async {
      final mockClient = MockClient(
        (_) async => http.Response('Internal Error', 500),
      );
      final repo = UpdateRepositoryImpl(
        HttpGitHubReleasesDataSource(mockClient),
        versionReader: () async => '1.0.0',
      );
      final result = await CheckForUpdatesUseCase(repo)();

      expect(result.status, UpdateCheckStatus.error);
      expect(result.errorMessage, isNotNull);
    });
  });
}

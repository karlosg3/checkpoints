import 'dart:convert';
import 'dart:io';

import 'package:checkpoints/features/updates/data/datasources/android_updater_platform.dart';
import 'package:checkpoints/features/updates/data/datasources/github_releases_datasource.dart';
import 'package:checkpoints/features/updates/data/repositories/update_repository_impl.dart';
import 'package:checkpoints/features/updates/domain/entities/semantic_version.dart';
import 'package:checkpoints/features/updates/domain/entities/update_check_result.dart';
import 'package:checkpoints/features/updates/domain/usecases/check_for_updates_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeAndroidPlatform implements AndroidUpdaterPlatform {
  _FakeAndroidPlatform({
    required this.tempDirPath,
    required this.fakeSha256,
  });

  final String tempDirPath;
  final String fakeSha256;
  bool canInstall = true;
  String? installedPath;
  bool openedSettings = false;
  bool cleanedUp = false;

  @override
  bool get isSupported => true;

  @override
  Future<SemanticVersion?> appVersion() async =>
      const SemanticVersion(major: 1, minor: 0, patch: 2, buildNumber: 3);

  @override
  Future<String> updatesDir() async => tempDirPath;

  @override
  Future<void> cleanup() async => cleanedUp = true;

  @override
  Future<String> sha256(String path) async => fakeSha256;

  @override
  Future<bool> canInstallPackages() async => canInstall;

  @override
  Future<void> openInstallPermissionSettings() async => openedSettings = true;

  @override
  Future<void> installApk(String path) async => installedPath = path;
}

void main() {
  group('SemanticVersion', () {
    test('compares versionCode first when available and falls back to SemVer',
        () {
      final v1 = SemanticVersion.tryParse('1.0.0+1')!;
      final v2 = SemanticVersion.tryParse('v1.2.3+14')!;
      final vPre = SemanticVersion.tryParse('v1.2.3-beta.1')!;
      final vSameNameNewBuild = SemanticVersion.tryParse('1.0.0+2')!;

      expect(v1.display, 'v1.0.0');
      expect(v2.displayWithBuild, 'v1.2.3 (14)');
      expect(vPre.isPreRelease, isTrue);
      expect(SemanticVersion.tryParse('not-a-version'), isNull);

      expect(v2.isNewerThan(v1), isTrue);
      expect(vSameNameNewBuild.isNewerThan(v1), isTrue);
      expect(v2.isNewerThan(vPre), isTrue);
      expect(vPre.isNewerThan(v1), isTrue);
      expect(v1.isNewerThan(v2), isFalse);
    });
  });

  group('CheckForUpdatesUseCase & In-App APK Download Standard', () {
    test('hydrates update.json, streams APK, verifies SHA-256, and reuses cache',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('cp_upd_test_');
      addTearDown(() => tempDir.delete(recursive: true));

      const apkBytes = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
      const expectedSha =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      var downloadCalls = 0;

      final mockClient = MockClient.streaming((request, bodyStream) async {
        final url = request.url.toString();
        if (url.endsWith('/releases/latest')) {
          final body = jsonEncode({
            'tag_name': 'v1.1.0',
            'name': 'Checkpoints v1.1.0',
            'body': '- Descarga in-app con SHA-256',
            'html_url':
                'https://github.com/karlosg3/checkpoints/releases/tag/v1.1.0',
            'published_at': '2027-01-15T18:00:00Z',
            'prerelease': false,
            'assets': [
              {
                'name': 'update.json',
                'browser_download_url':
                    'https://github.com/karlosg3/checkpoints/releases/download/v1.1.0/update.json',
              },
              {
                'name': 'checkpoints-v1.1.0-android.apk',
                'size': apkBytes.length,
                'browser_download_url':
                    'https://github.com/karlosg3/checkpoints/releases/download/v1.1.0/checkpoints-v1.1.0-android.apk',
              },
            ],
          });
          return http.StreamedResponse(
            Stream.value(utf8.encode(body)),
            200,
          );
        }
        if (url.endsWith('/update.json')) {
          final manifest = jsonEncode({
            'tag': 'v1.1.0',
            'versionName': '1.1.0',
            'versionCode': 4,
            'apkName': 'checkpoints-v1.1.0-android.apk',
            'size': apkBytes.length,
            'sha256': expectedSha,
            'notes': 'Notas del manifiesto',
          });
          return http.StreamedResponse(
            Stream.value(utf8.encode(manifest)),
            200,
          );
        }
        if (url.endsWith('.apk')) {
          downloadCalls++;
          return http.StreamedResponse(
            Stream.value(apkBytes),
            200,
            contentLength: apkBytes.length,
          );
        }
        return http.StreamedResponse(Stream.value(const []), 404);
      });

      final platform = _FakeAndroidPlatform(
        tempDirPath: tempDir.path,
        fakeSha256: expectedSha,
      );
      final repo = UpdateRepositoryImpl(
        HttpGitHubReleasesDataSource(mockClient),
        platform: platform,
      );

      final result = await CheckForUpdatesUseCase(repo)();
      expect(result.status, UpdateCheckStatus.updateAvailable);
      expect(result.hasUpdate, isTrue);
      expect(result.latestRelease?.version.buildNumber, 4);
      expect(result.latestRelease?.sha256, expectedSha);

      var sawVerifying = false;
      final downloadedPath = await repo.downloadAndVerifyApk(
        result.latestRelease!,
        onVerifying: () => sawVerifying = true,
      );
      expect(downloadCalls, 1);
      expect(sawVerifying, isTrue);
      expect(await File(downloadedPath).exists(), isTrue);

      // Second call reuses the verified cached APK without re-downloading!
      final cachedPath = await repo.downloadAndVerifyApk(result.latestRelease!);
      expect(cachedPath, downloadedPath);
      expect(downloadCalls, 1);
    });

    test('deletes corrupted APK if SHA-256 verification fails', () async {
      final tempDir = await Directory.systemTemp.createTemp('cp_upd_bad_');
      addTearDown(() => tempDir.delete(recursive: true));

      const apkBytes = [1, 2, 3, 4];
      const expectedSha =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const wrongSha =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

      final mockClient = MockClient.streaming((request, _) async {
        final url = request.url.toString();
        if (url.endsWith('/releases/latest')) {
          final body = jsonEncode({
            'tag_name': 'v1.2.0',
            'name': 'Checkpoints v1.2.0',
            'body': 'Release',
            'html_url':
                'https://github.com/karlosg3/checkpoints/releases/tag/v1.2.0',
            'assets': [
              {
                'name': 'checkpoints-v1.2.0-checksums.sha256',
                'browser_download_url':
                    'https://github.com/karlosg3/checkpoints/releases/download/v1.2.0/checkpoints-v1.2.0-checksums.sha256',
              },
              {
                'name': 'checkpoints-v1.2.0-android.apk',
                'size': apkBytes.length,
                'browser_download_url':
                    'https://github.com/karlosg3/checkpoints/releases/download/v1.2.0/checkpoints-v1.2.0-android.apk',
              },
            ],
          });
          return http.StreamedResponse(Stream.value(utf8.encode(body)), 200);
        }
        if (url.endsWith('.sha256')) {
          return http.StreamedResponse(
            Stream.value(
              utf8.encode('$expectedSha  checkpoints-v1.2.0-android.apk\n'),
            ),
            200,
          );
        }
        return http.StreamedResponse(
          Stream.value(apkBytes),
          200,
          contentLength: apkBytes.length,
        );
      });

      final repo = UpdateRepositoryImpl(
        HttpGitHubReleasesDataSource(mockClient),
        platform: _FakeAndroidPlatform(
          tempDirPath: tempDir.path,
          fakeSha256: wrongSha,
        ),
      );
      final result = await CheckForUpdatesUseCase(repo)();

      await expectLater(
        () => repo.downloadAndVerifyApk(result.latestRelease!),
        throwsStateError,
      );
      expect(tempDir.listSync(), isEmpty);
    });

    test('handles HTTP 404 gracefully as noReleasesYet', () async {
      final mockClient = MockClient(
        (_) async => http.Response('{"message":"Not Found"}', 404),
      );
      final repo = UpdateRepositoryImpl(
        HttpGitHubReleasesDataSource(mockClient),
        versionReader: () async =>
            const SemanticVersion(major: 1, minor: 0, patch: 0, buildNumber: 1),
      );
      final result = await CheckForUpdatesUseCase(repo)();

      expect(result.status, UpdateCheckStatus.noReleasesYet);
      expect(result.hasUpdate, isFalse);
    });
  });
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/update_check_result.dart';
import '../../domain/repositories/update_repository.dart';
import '../models/github_release_model.dart';

abstract interface class GitHubReleasesDataSource {
  Future<GitHubReleaseModel?> fetchLatestRelease();

  Future<void> downloadToFile(
    String url,
    File destination, {
    int? expectedSizeBytes,
    DownloadProgressCallback? onProgress,
    UpdateCancelToken? cancelToken,
  });
}

class HttpGitHubReleasesDataSource implements GitHubReleasesDataSource {
  HttpGitHubReleasesDataSource(
    this._client, {
    this.owner = AppConstants.githubOwner,
    this.repo = AppConstants.githubRepo,
  });

  final http.Client _client;
  final String owner;
  final String repo;

  static const Duration _apiTimeout = Duration(seconds: 10);
  static const Duration _stallTimeout = Duration(seconds: 30);

  Uri get latestReleaseUri =>
      Uri.https('api.github.com', '/repos/$owner/$repo/releases/latest');

  @override
  Future<GitHubReleaseModel?> fetchLatestRelease() async {
    final response = await _client
        .get(
          latestReleaseUri,
          headers: const {
            'Accept': 'application/vnd.github+json',
            'User-Agent': 'Checkpoints-Flutter-App',
            'X-GitHub-Api-Version': '2022-11-28',
          },
        )
        .timeout(_apiTimeout);

    if (response.statusCode == 404) {
      return null;
    }

    if (response.statusCode != 200) {
      throw Exception(
        'GitHub API respondió con código ${response.statusCode}.',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Respuesta inesperada de GitHub Releases.');
    }

    var model = GitHubReleaseModel.fromJson(decoded);

    // Hydrate standard `update.json` manifest when published alongside the APK.
    if (model.manifestUrl != null) {
      try {
        final manifestRes = await _client
            .get(
              Uri.parse(model.manifestUrl!),
              headers: const {'User-Agent': 'Checkpoints-Flutter-App'},
            )
            .timeout(_apiTimeout);
        if (manifestRes.statusCode == 200) {
          final m = jsonDecode(manifestRes.body);
          if (m is Map<String, dynamic>) {
            model = model.withManifest(
              versionName: m['versionName'] as String?,
              versionCode: (m['versionCode'] as num?)?.toInt(),
              size: (m['size'] as num?)?.toInt(),
              sha256: m['sha256'] as String?,
              notes: m['notes'] as String?,
            );
          }
        }
      } catch (_) {
        // Non-fatal: continue with tag/asset metadata.
      }
    }

    // Fallback to `.sha256` checksum file if `update.json` wasn't present.
    if (model.sha256 == null && model.checksumsUrl != null) {
      try {
        final shaRes = await _client
            .get(
              Uri.parse(model.checksumsUrl!),
              headers: const {'User-Agent': 'Checkpoints-Flutter-App'},
            )
            .timeout(_apiTimeout);
        if (shaRes.statusCode == 200) {
          final parsedHash = GitHubReleaseModel.parseSha256ForAsset(
            shaRes.body,
            model.apkFileName,
          );
          if (parsedHash != null) {
            model = model.withManifest(sha256: parsedHash);
          }
        }
      } catch (_) {
        // Non-fatal: download still proceeds cleanly.
      }
    }

    return model;
  }

  @override
  Future<void> downloadToFile(
    String url,
    File destination, {
    int? expectedSizeBytes,
    DownloadProgressCallback? onProgress,
    UpdateCancelToken? cancelToken,
  }) async {
    if (cancelToken?.isCancelled ?? false) {
      throw const UpdateCancelledException();
    }

    final request = http.Request('GET', Uri.parse(url))
      ..headers['User-Agent'] = 'Checkpoints-Flutter-App'
      ..headers['Accept'] = 'application/octet-stream';

    final response = await _client.send(request).timeout(_stallTimeout);
    if (response.statusCode != 200) {
      throw HttpException(
        'No se pudo descargar el APK (HTTP ${response.statusCode}).',
      );
    }

    final totalBytes =
        (response.contentLength != null && response.contentLength! > 0)
            ? response.contentLength
            : expectedSizeBytes;

    final sink = destination.openWrite();
    StreamSubscription<List<int>>? subscription;
    final completer = Completer<void>();
    var received = 0;

    void finishError(Object error, StackTrace stack) {
      if (!completer.isCompleted) completer.completeError(error, stack);
    }

    cancelToken?.attach(() {
      subscription?.cancel();
      finishError(const UpdateCancelledException(), StackTrace.current);
    });

    subscription = response.stream.timeout(_stallTimeout).listen(
      (chunk) {
        if (cancelToken?.isCancelled ?? false) return;
        sink.add(chunk);
        received += chunk.length;
        final progress = (totalBytes != null && totalBytes > 0)
            ? (received / totalBytes).clamp(0.0, 1.0)
            : null;
        onProgress?.call(progress, received, totalBytes);
      },
      onError: finishError,
      onDone: () {
        if (!completer.isCompleted) completer.complete();
      },
      cancelOnError: true,
    );

    try {
      await completer.future;
      await sink.flush();
    } finally {
      await subscription.cancel();
      await sink.close();
    }
  }
}

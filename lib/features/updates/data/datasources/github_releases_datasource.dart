import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/app_constants.dart';
import '../models/github_release_model.dart';

abstract interface class GitHubReleasesDataSource {
  Future<GitHubReleaseModel?> fetchLatestRelease();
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
        .timeout(const Duration(seconds: 8));

    // GitHub returns 404 when no published (non-draft, non-prerelease) releases exist yet.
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

    return GitHubReleaseModel.fromJson(decoded);
  }
}

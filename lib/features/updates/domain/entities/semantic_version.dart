/// Pure Dart Semantic Version parser and comparator supporting tags like
/// `v1.2.3`, `1.2.3+4`, `v2.0.0-beta.1`, plus optional Android `buildNumber`
/// (`versionCode`) comparison per the `app-self-updater` standard.
class SemanticVersion implements Comparable<SemanticVersion> {
  const SemanticVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.preRelease,
    this.buildNumber,
  });

  final int major;
  final int minor;
  final int patch;
  final String? preRelease;
  final int? buildNumber;

  static final RegExp _pattern = RegExp(
    r'^v?(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?(?:\+(\d+))?$',
  );

  static SemanticVersion? tryParse(String raw, {int? buildNumberOverride}) {
    final trimmed = raw.trim();
    final match = _pattern.firstMatch(trimmed);
    if (match == null) return null;

    return SemanticVersion(
      major: int.parse(match.group(1)!),
      minor: int.parse(match.group(2)!),
      patch: int.parse(match.group(3)!),
      preRelease: match.group(4),
      buildNumber: buildNumberOverride ??
          (match.group(5) != null ? int.tryParse(match.group(5)!) : null),
    );
  }

  SemanticVersion withBuildNumber(int? code) => SemanticVersion(
        major: major,
        minor: minor,
        patch: patch,
        preRelease: preRelease,
        buildNumber: code,
      );

  bool get isPreRelease => preRelease != null && preRelease!.isNotEmpty;

  String get display =>
      'v$major.$minor.$patch${isPreRelease ? '-$preRelease' : ''}';

  String get displayWithBuild =>
      buildNumber != null ? '$display ($buildNumber)' : display;

  /// Compares by numeric `buildNumber` (`versionCode`) first when both sides
  /// provide a valid positive build number; otherwise falls back to SemVer.
  bool isNewerThan(SemanticVersion other) {
    final myCode = buildNumber;
    final otherCode = other.buildNumber;
    if (myCode != null && otherCode != null && myCode > 0 && otherCode > 0) {
      return myCode > otherCode;
    }
    return compareTo(other) > 0;
  }

  @override
  int compareTo(SemanticVersion other) {
    final majorCmp = major.compareTo(other.major);
    if (majorCmp != 0) return majorCmp;

    final minorCmp = minor.compareTo(other.minor);
    if (minorCmp != 0) return minorCmp;

    final patchCmp = patch.compareTo(other.patch);
    if (patchCmp != 0) return patchCmp;

    // Stable release has higher precedence than pre-release of same version.
    if (!isPreRelease && other.isPreRelease) return 1;
    if (isPreRelease && !other.isPreRelease) return -1;

    if (isPreRelease && other.isPreRelease) {
      final aParts = preRelease!.split('.');
      final bParts = other.preRelease!.split('.');
      final minLen =
          aParts.length < bParts.length ? aParts.length : bParts.length;
      for (var i = 0; i < minLen; i++) {
        final aNum = int.tryParse(aParts[i]);
        final bNum = int.tryParse(bParts[i]);
        if (aNum != null && bNum != null) {
          final cmp = aNum.compareTo(bNum);
          if (cmp != 0) return cmp;
        } else {
          final cmp = aParts[i].compareTo(bParts[i]);
          if (cmp != 0) return cmp;
        }
      }
      return aParts.length.compareTo(bParts.length);
    }

    return 0;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SemanticVersion &&
        other.major == major &&
        other.minor == minor &&
        other.patch == patch &&
        other.preRelease == preRelease &&
        other.buildNumber == buildNumber;
  }

  @override
  int get hashCode =>
      Object.hash(major, minor, patch, preRelease, buildNumber);

  @override
  String toString() => display;
}

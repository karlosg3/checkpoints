---
name: app-self-updater
description: >-
  Unified standard for self-updating personal mobile (Flutter/Android) and desktop (Tauri)
  apps without an app store. Covers release distribution across public GitHub repos, private
  repos with Neon Object Storage, and private repos without Neon; standard update.json
  manifests; streaming in-app APK download with cancellation and SHA-256 verification;
  native Android FileProvider + REQUEST_INSTALL_PACKAGES installation; and manual GitHub
  Actions release workflows with Google Drive keystore backups.
---

# App Self-Updater Standard

A single, cohesive architecture for shipping signed in-place updates across personal apps—whether the repository is **public or private**, and whether the app uses **Neon or is offline-first**.

Synthesized from the production patterns in `out-finder-app`, `selfcare`, `checkpoints`, and `SchemaCrafter`.

---

## 1. Distribution Mode Decision Matrix

Pick the exact transport adapter for your project while keeping the **domain model, manifest schema, SHA-256 check, and Android native installer 100% identical**:

| Project Profile | Recommended Mode | Release Source | Auth Required in App? | Reference App |
| :--- | :--- | :--- | :--- | :--- |
| **Public GitHub repo** (no backend / offline-first) | **Mode A — Public GitHub Releases** | `GET /repos/<owner>/<repo>/releases/latest` + `update.json` + `.apk` | **No** (zero tokens) | `checkpoints`, `SchemaCrafter` |
| **Private GitHub repo + Neon** | **Mode B — Neon Object Storage** | Bucket `versiones` containing `update.json` + `<app>-vX.Y.Z.apk` | Uses existing Neon storage credentials (no GitHub PAT needed) | `out-finder-app` |
| **Private GitHub repo (no Neon)** | **Mode C — Private GitHub Releases** | `GET /repos/<owner>/<repo>/releases/latest` with fine-grained `Contents: Read-only` token | Optional read-only PAT stored in `FlutterSecureStorage` (never hardcoded in source) | `selfcare` |

> [!IMPORTANT]
> Never embed a broad personal access token or a release signing keystore inside a Git repository. Keep release keystores in a private Google Drive folder (`<App> - Respaldo Secretos`) and inject them into CI exclusively through GitHub Actions Secrets.

---

## 2. Standard Release Manifest (`update.json`)

Every release workflow MUST publish an `update.json` alongside the signed binary and `.sha256` file:

```json
{
  "tag": "v1.2.0",
  "versionName": "1.2.0",
  "versionCode": 4,
  "apkName": "checkpoints-v1.2.0-android.apk",
  "size": 54963776,
  "sha256": "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
  "notes": "Resumen claro de los cambios de esta versión."
}
```

### Version Comparison Rules
1. **Primary comparison:** Compare integer `versionCode` (`PackageInfoCompat.getLongVersionCode`) when present in `update.json` (`remote.versionCode > local.versionCode`). This avoids ambiguity across hotfix rebuilds.
2. **Fallback comparison:** Parse strict SemVer (`major.minor.patch`, ignoring pre-releases and drafts unless explicitly opted in).
3. **Never downgrade:** Ignore any release whose `versionCode <= local.versionCode` (or `semver <= local.semver`).

---

## 3. Clean Architecture Layout (Flutter / Android)

Keep transport, native Android calls, and UI strictly decoupled:

```text
lib/features/updates/
├── domain/
│   ├── entities/
│   │   ├── app_release.dart         # tag, versionName, versionCode, fileName, downloadUrl, size, sha256, notes
│   │   ├── semantic_version.dart    # SemVer + versionCode comparison
│   │   └── update_check_result.dart # idle, checking, upToDate, updateAvailable, downloading, verifying, readyToInstall, needsPermission, noReleasesYet, error
│   ├── repositories/
│   │   └── update_repository.dart   # Abstract ReleaseProvider + Download + Native Installer bridge
│   └── usecases/
│       └── check_for_updates_usecase.dart
├── data/
│   ├── datasources/
│   │   ├── github_releases_datasource.dart  # Mode A / Mode C (supports optional token & update.json)
│   │   └── android_updater_platform.dart    # MethodChannel bridge to AppUpdater.kt
│   └── repositories/
│       └── update_repository_impl.dart
└── presentation/
    ├── providers/
    │   └── update_providers.dart    # Riverpod Notifier with lifecycle resume check (throttle 15m) + download/cancel state
    └── widgets/
        ├── update_available_banner.dart
        ├── update_dialog.dart       # Progress bar, Cancel button, SHA-256 verification state, Install trigger
        └── update_settings_card.dart
```

---

## 4. Safe In-App Download, Integrity & Install Flow

Always implement these 7 safeguards (combining the strongest practices from `out-finder-app` and `selfcare`):

1. **Private cache storage (`cacheDir/updates/`):** Store downloads exclusively under `cacheDir/updates/`. Never request broad external storage permissions.
2. **Atomic `.part` streaming + stall timeout:** Stream chunks to `<apkName>.part` with a `30s` per-chunk stall timeout, emit live progress (`received / total`), support user cancellation (`CancelToken`), and atomically rename `.part` → `.apk` only upon completion.
3. **Cache reuse on retry:** Before downloading, check if `<apkName>` already exists in `cacheDir/updates/` and matches the expected `sha256` (and `size` if known). If valid, skip re-downloading and jump directly to install (crucial when the user returns from granting the Android install permission!).
4. **Mandatory SHA-256 verification:** Compute SHA-256 (natively in Kotlin `AppUpdater.kt` or via `package:crypto`) before handing the file to Android's package installer. Delete corrupted files immediately and surface a clear retry message.
5. **Path-traversal guard:** In `AppUpdater.kt`, verify `target.canonicalFile.path.startsWith(updatesDir.canonicalFile.path + File.separator)` before hashing or installing.
6. **Graceful Android 8–16 permission flow (`REQUEST_INSTALL_PACKAGES`):**
   - Check `canRequestPackageInstalls()` first.
   - If `false`, show clear guidance (*"Activa 'Instalar apps desconocidas' para esta app y vuelve aquí"*) and open `Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES` scoped to `package:<applicationId>`.
   - If `true`, launch `Intent(Intent.ACTION_VIEW)` with `FileProvider.getUriForFile(..., "${applicationId}.updates", file)`, MIME `application/vnd.android.package-archive`, and `FLAG_GRANT_READ_URI_PERMISSION | FLAG_ACTIVITY_NEW_TASK`.
7. **Automatic startup cleanup:** On app launch, call `cleanup()` once no download is active to delete residual `.apk` and `.part` files left over after a successful update.

See [references/android-native-bridge.md](./references/android-native-bridge.md) for exact Kotlin & Manifest templates.

---

## 5. Manual Release Workflow & Keystore Standard

1. **Signing key persistence:** To guarantee **in-place updates without losing local app data**, every release MUST be signed with the same persistent PKCS12 keystore (`<app>-release.jks`), never GitHub's ephemeral debug keystore.
2. **Private Drive backup convention:** Store `<app>-release.jks`, `key.properties`, and `LEEME.md` inside a private Google Drive folder named `<App> - Respaldo Secretos`.
3. **GitHub Actions Secrets:** Register exactly these 4 repository secrets:
   - `ANDROID_KEYSTORE_BASE64`
   - `ANDROID_KEYSTORE_PASSWORD`
   - `ANDROID_KEY_ALIAS`
   - `ANDROID_KEY_PASSWORD`
4. **Manual trigger (`workflow_dispatch`):** Prefer strictly manual releases (`on: workflow_dispatch`) with `version`, `build_number`, `release_notes`, `prerelease`, `draft`, and `bump_pubspec` inputs. Always run `flutter analyze` and `flutter test` before building, emit `.apk` + `.aab` + `.sha256` + `update.json`, and clean up the decoded keystore in an `if: always()` step.

See [references/release-workflow.md](./references/release-workflow.md) and [references/architecture-comparison.md](./references/architecture-comparison.md).

---

## 6. UX Principles

- **Quiet & non-blocking:** Check silently on startup and on app resume (throttled to every 15 minutes). Never block the app or show error popups when offline.
- **Honest feedback:** Show exact download progress (`MB / MB` or `%`), a working **Cancel** button during download, a brief *"Verificando integridad..."* state, and clear reassurance: *"Se instala encima sin borrar tus datos"*.
- **Graceful fallback:** On non-Android platforms (iOS / Web), open the release URL externally instead of calling the Android `MethodChannel`.

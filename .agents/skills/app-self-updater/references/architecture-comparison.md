# Comparison of Reference Implementations

Summary of the 4 reference apps audited to design the unified `app-self-updater` standard:

| Feature | `out-finder-app` | `selfcare` | `checkpoints` (before standard) | `SchemaCrafter` | **Unified Standard** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Platform** | Flutter (Android) | Flutter (Android) | Flutter (Android/iOS/Web) | Tauri (Linux Desktop) | Flutter (Android primary) + Tauri notes |
| **Repo visibility** | Private | Private | Public | Public | All 3 modes supported via adapter |
| **Uses Neon?** | Yes (DB + Object Storage) | Yes (DB + Storage, releases on GitHub) | No (offline-first) | No | Mode A (Public GH), Mode B (Neon), Mode C (Private GH + PAT) |
| **Manifest** | `ultima.json` (in Neon `versiones` bucket) | `update.json` (GitHub Release asset) | Tag-only (now upgraded to `update.json`) | Release assets + `.sha256` | Canonical `update.json` (`tag`, `versionName`, `versionCode`, `apkName`, `size`, `sha256`, `notes`) |
| **Version check** | `versionCode` via `MethodChannel` | `versionCode` + SemVer fallback | SemVer via `package_info_plus` | Strict SemVer in Rust | `versionCode` primary + SemVer fallback via `AppUpdater.kt` |
| **Download UX** | Streaming in-app (`0-100%`), `30s` stall timeout, cache reuse | Streaming in-app (`0-100%`), `CancelToken`, cleanup on boot | External browser URL | Streaming in-app (`0-100%`) | Streaming in-app to `.part` -> `.apk`, `30s` timeout, `CancelToken`, cache reuse, boot cleanup |
| **Integrity check** | Size + SHA-256 (Dart `crypto`) | Native SHA-256 (`AppUpdater.kt`) + path traversal guard | SHA-256 generated in CI only | SHA-256 in Rust | Mandatory native SHA-256 + path-traversal guard before install |
| **Android Install** | `FileProvider` + `ACTION_VIEW` | `canRequestPackageInstalls()` + Settings redirect + `FileProvider` | External browser | `.deb` installer | Full `AppUpdater.kt` permission check + `FileProvider` + `ACTION_VIEW` |
| **Release Trigger** | Manual Neon upload | Manual `workflow_dispatch` | Manual `workflow_dispatch` | Push to `main` / manual | Manual `workflow_dispatch` with CI gate + signed keystore |

# Manual Release Workflow & Signing Standard

## Keystore Backup Convention (Google Drive)

Every production Android app should have a dedicated private folder in Google Drive:

- Folder: `<AppName> - Respaldo Secretos` (strictly private to owner)
- Contents:
  1. `<app>-release.jks` (PKCS12, RSA 2048-bit, validity 10,000 days)
  2. `key.properties` (`storePassword`, `keyPassword`, `keyAlias`, `storeFile`)
  3. `LEEME.md` (certificate SHA-256 fingerprint, secret names, local build instructions)

## Required GitHub Actions Secrets

| Secret Name | Purpose |
| :--- | :--- |
| `ANDROID_KEYSTORE_BASE64` | Single-line Base64 of `<app>-release.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | `storePassword` |
| `ANDROID_KEY_ALIAS` | Keystore alias |
| `ANDROID_KEY_PASSWORD` | `keyPassword` |

## Required Release Artifacts

Every run of `.github/workflows/release.yml` produces and uploads:
1. `<app>-v<version>-android.apk` (signed release APK)
2. `<app>-v<version>-android.aab` (signed Android App Bundle)
3. `<app>-v<version>-checksums.sha256`
4. `update.json` (canonical manifest with `tag`, `versionName`, `versionCode`, `apkName`, `size`, `sha256`, `notes`)

## `update.json` Generation Snippet (GitHub Actions)

```bash
APK_NAME="${APP_SLUG}-${TAG}-android.apk"
SHA256=$(sha256sum "release_assets/${APK_NAME}" | awk '{print $1}')
APK_SIZE=$(stat -c%s "release_assets/${APK_NAME}")

python3 -c '
import json, os
manifest = {
    "tag": os.environ["TAG"],
    "versionName": os.environ["VERSION"],
    "versionCode": int(os.environ["BUILD_NUMBER"]),
    "apkName": os.environ["APK_NAME"],
    "size": int(os.environ["APK_SIZE"]),
    "sha256": os.environ["SHA256"],
    "notes": os.environ.get("CUSTOM_NOTES", "").strip(),
}
with open("release_assets/update.json", "w", encoding="utf-8") as f:
    json.dump(manifest, f, ensure_ascii=False, indent=2)
'
```

## Publishing to Neon Object Storage (Mode B — Private Repos with Neon)

When the repository is private and the app already uses Neon, upload both `release_assets/${APK_NAME}` and `release_assets/update.json` to the `versiones` bucket in Neon Object Storage instead of requiring a GitHub PAT inside the mobile app.

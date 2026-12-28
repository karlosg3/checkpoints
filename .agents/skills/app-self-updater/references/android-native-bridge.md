# Android Native Updater Bridge (Kotlin + FileProvider)

Reference templates for Flutter/Android apps implementing in-app APK verification and installation with zero third-party installer plugins.

## 1. `android/app/src/main/res/xml/update_paths.xml`

Expose **only** the app-private `cacheDir/updates/` subdirectory:

```xml
<?xml version="1.0" encoding="utf-8"?>
<paths>
    <cache-path name="updates" path="updates/" />
</paths>
```

## 2. `android/app/src/main/AndroidManifest.xml`

Add permissions at `<manifest>` root:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES"/>
```

Add `FileProvider` inside `<application>`:

```xml
<provider
    android:name="androidx.core.content.FileProvider"
    android:authorities="${applicationId}.updates"
    android:exported="false"
    android:grantUriPermissions="true">
    <meta-data
        android:name="android.support.FILE_PROVIDER_PATHS"
        android:resource="@xml/update_paths" />
</provider>
```

## 3. `AppUpdater.kt`

Place alongside `MainActivity.kt` under `android/app/src/main/kotlin/<package>/AppUpdater.kt`:

```kotlin
package com.example.app

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import androidx.core.content.pm.PackageInfoCompat
import java.io.File
import java.io.FileInputStream
import java.security.MessageDigest

object AppUpdater {
    private const val UPDATES_SUBDIR = "updates"

    fun appVersion(context: Context): Map<String, Any> {
        val pm = context.packageManager
        val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.getPackageInfo(context.packageName, PackageManager.PackageInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.getPackageInfo(context.packageName, 0)
        }
        return mapOf(
            "versionName" to (info.versionName ?: "0.0.0"),
            "versionCode" to PackageInfoCompat.getLongVersionCode(info),
        )
    }

    fun updatesDir(context: Context): File =
        File(context.cacheDir, UPDATES_SUBDIR).apply { mkdirs() }

    fun cleanup(context: Context) {
        val dir = File(context.cacheDir, UPDATES_SUBDIR)
        if (!dir.exists()) return
        dir.listFiles()?.forEach { file ->
            if (file.isFile && (file.name.endsWith(".apk") || file.name.endsWith(".part"))) {
                file.delete()
            }
        }
    }

    fun sha256(context: Context, path: String): String {
        val file = resolveUpdateFile(context, path)
        val digest = MessageDigest.getInstance("SHA-256")
        val buffer = ByteArray(64 * 1024)
        FileInputStream(file).use { input ->
            while (true) {
                val read = input.read(buffer)
                if (read <= 0) break
                digest.update(buffer, 0, read)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }

    fun canInstallPackages(context: Context): Boolean =
        context.packageManager.canRequestPackageInstalls()

    fun openInstallPermissionSettings(activity: Activity) {
        val intent = Intent(
            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
            Uri.parse("package:${activity.packageName}"),
        ).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        activity.startActivity(intent)
    }

    fun installApk(activity: Activity, path: String) {
        val file = resolveUpdateFile(activity, path)
        val uri = FileProvider.getUriForFile(
            activity,
            "${activity.packageName}.updates",
            file,
        )
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        activity.startActivity(intent)
    }

    private fun resolveUpdateFile(context: Context, path: String): File {
        val root = updatesDir(context).canonicalFile
        val target = File(path).canonicalFile
        require(target.isFile) { "Update file does not exist." }
        require(target.path.startsWith(root.path + File.separator)) {
            "Update path outside allowed cache/updates directory."
        }
        return target
    }
}
```

## 4. `MainActivity.kt` MethodChannel Registration

```kotlin
MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "<app>/updater")
    .setMethodCallHandler { call, result ->
        try {
            when (call.method) {
                "appVersion" -> result.success(AppUpdater.appVersion(this))
                "updatesDir" -> result.success(AppUpdater.updatesDir(this).absolutePath)
                "cleanup" -> {
                    AppUpdater.cleanup(this)
                    result.success(null)
                }
                "sha256" -> result.success(AppUpdater.sha256(this, call.arguments as String))
                "canInstallPackages" -> result.success(AppUpdater.canInstallPackages(this))
                "openInstallPermissionSettings" -> {
                    AppUpdater.openInstallPermissionSettings(this)
                    result.success(null)
                }
                "installApk" -> {
                    AppUpdater.installApk(this, call.arguments as String)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("UPDATER_ERROR", e.message, null)
        }
    }
```

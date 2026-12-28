package com.karlosg3.checkpoints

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

/**
 * Native Android bridge implementing the `app-self-updater` standard:
 * reads installed versionName/versionCode, manages cacheDir/updates/,
 * computes SHA-256 with path-traversal protection, checks install permission,
 * and launches Android's system package installer via FileProvider.
 */
object AppUpdater {
    private const val UPDATES_SUBDIR = "updates"

    fun appVersion(context: Context): Map<String, Any> {
        val pm = context.packageManager
        val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.getPackageInfo(
                context.packageName,
                PackageManager.PackageInfoFlags.of(0),
            )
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
        require(target.isFile) { "No existe el archivo de actualización." }
        require(target.path.startsWith(root.path + File.separator)) {
            "Ruta de actualización fuera del directorio permitido."
        }
        return target
    }
}

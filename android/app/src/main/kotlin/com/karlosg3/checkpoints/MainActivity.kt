package com.karlosg3.checkpoints

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "checkpoints/updater")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "appVersion" -> result.success(AppUpdater.appVersion(this))
                        "updatesDir" -> result.success(AppUpdater.updatesDir(this).absolutePath)
                        "cleanup" -> {
                            AppUpdater.cleanup(this)
                            result.success(null)
                        }
                        "sha256" -> result.success(
                            AppUpdater.sha256(this, call.arguments as String),
                        )
                        "canInstallPackages" -> result.success(
                            AppUpdater.canInstallPackages(this),
                        )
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
    }
}

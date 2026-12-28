import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/entities/semantic_version.dart';

abstract interface class AndroidUpdaterPlatform {
  bool get isSupported;
  Future<SemanticVersion?> appVersion();
  Future<String> updatesDir();
  Future<void> cleanup();
  Future<String> sha256(String path);
  Future<bool> canInstallPackages();
  Future<void> openInstallPermissionSettings();
  Future<void> installApk(String path);
}

class MethodChannelAndroidUpdaterPlatform implements AndroidUpdaterPlatform {
  const MethodChannelAndroidUpdaterPlatform();

  static const MethodChannel _channel = MethodChannel('checkpoints/updater');

  @override
  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<SemanticVersion?> appVersion() async {
    if (!isSupported) return null;
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>('appVersion');
      final name = (map?['versionName'] as String?)?.trim();
      final code = (map?['versionCode'] as num?)?.toInt();
      if (name == null || name.isEmpty) return null;
      return SemanticVersion.tryParse(name, buildNumberOverride: code);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String> updatesDir() async {
    final path = await _channel.invokeMethod<String>('updatesDir');
    if (path == null || path.isEmpty) {
      throw StateError('No se pudo obtener el directorio de actualizaciones.');
    }
    return path;
  }

  @override
  Future<void> cleanup() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('cleanup');
    } catch (_) {
      // Non-fatal cleanup error.
    }
  }

  @override
  Future<String> sha256(String path) async {
    final digest = await _channel.invokeMethod<String>('sha256', path);
    if (digest == null || digest.isEmpty) {
      throw const FormatException('No se pudo calcular el SHA-256 del APK.');
    }
    return digest.toLowerCase();
  }

  @override
  Future<bool> canInstallPackages() async {
    if (!isSupported) return false;
    return (await _channel.invokeMethod<bool>('canInstallPackages')) ?? false;
  }

  @override
  Future<void> openInstallPermissionSettings() async {
    if (!isSupported) return;
    await _channel.invokeMethod<void>('openInstallPermissionSettings');
  }

  @override
  Future<void> installApk(String path) async {
    if (!isSupported) return;
    await _channel.invokeMethod<void>('installApk', path);
  }
}

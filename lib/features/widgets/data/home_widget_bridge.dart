import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/home_widget_kind.dart';

/// Platform abstraction for syncing Android home-screen widgets and requesting
/// native launcher pinning (`AppWidgetManager.requestPinAppWidget`).
abstract interface class HomeWidgetBridge {
  bool get isSupported;

  Future<void> syncWidgets(HomeWidgetsSnapshot snapshot);

  Future<bool> requestPinWidget(HomeWidgetKind kind);
}

class AndroidHomeWidgetBridge implements HomeWidgetBridge {
  static const MethodChannel _channel = MethodChannel('checkpoints/widgets');

  @override
  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> syncWidgets(HomeWidgetsSnapshot snapshot) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('syncWidgets', snapshot.toMap());
    } on MissingPluginException {
      // Safe no-op in widget tests or non-Android shells.
    } on PlatformException {
      // Widget refresh is best-effort and must never break goal mutations.
    }
  }

  @override
  Future<bool> requestPinWidget(HomeWidgetKind kind) async {
    if (!isSupported) return false;
    try {
      final result = await _channel.invokeMethod<bool>(
        'requestPinWidget',
        kind.wireValue,
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

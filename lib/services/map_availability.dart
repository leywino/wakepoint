import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Native map configuration status. On iOS the Google Maps SDK aborts the
/// process when a platform view is created without an API key, so the Dart
/// side must not build a map until the native side confirms it is configured.
class MapAvailability {
  static const MethodChannel _channel = MethodChannel(
    'com.leywin.wakepoint/maps',
  );

  static Future<bool> isConfigured() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return true;
    try {
      final configured = await _channel.invokeMethod<bool>('isConfigured');
      return configured ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }
}

import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/utils/logger.dart';

part 'widget_service.g.dart';

/// Keeps the Android home-screen widget in sync with persisted trip state.
/// iOS has no equivalent; its Live Activity is a separate service.
abstract class WidgetService {
  Future<void> update({
    required bool isTracking,
    String? destinationName,
    String? tripId,
    double? distanceMeters,
    bool isApproaching = false,
    DateTime? updatedAt,
  });

  Future<void> clear();
}

class PlatformWidgetService implements WidgetService {
  static const MethodChannel _channel = MethodChannel(
    'com.leywin.wakepoint/widget',
  );

  @override
  Future<void> update({
    required bool isTracking,
    String? destinationName,
    String? tripId,
    double? distanceMeters,
    bool isApproaching = false,
    DateTime? updatedAt,
  }) async {
    try {
      await _channel.invokeMethod<void>('update', {
        'isTracking': isTracking,
        'destinationName': destinationName,
        'tripId': tripId,
        'distanceMeters': distanceMeters,
        'isApproaching': isApproaching,
        'updatedAt': (updatedAt ?? DateTime.now()).millisecondsSinceEpoch,
      });
    } on MissingPluginException {
      // Desktop/iOS builds do not have the Android widget channel.
    } on PlatformException catch (error) {
      log('Unable to update the home-screen widget: $error', tag: 'Widget');
    }
  }

  @override
  Future<void> clear() => update(isTracking: false, updatedAt: DateTime.now());
}

@Riverpod(keepAlive: true)
WidgetService widgetService(Ref ref) => PlatformWidgetService();

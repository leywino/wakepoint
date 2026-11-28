import 'package:flutter/services.dart';
import 'package:wakepoint/models/geofence.dart';
import 'package:wakepoint/utils/logger.dart';

/// Bridges Flutter to the platform geofencing implementation.
///
/// Android uses Play Services geofencing; iOS uses Core Location region
/// monitoring. Both expose the same method-channel contract so the rest of the
/// app does not branch on the platform.
class GeofenceService {
  static const MethodChannel _channel = MethodChannel(
    'com.leywin.wakepoint/geofencing',
  );

  void setEventHandler(Future<void> Function(Map<String, dynamic>)? handler) {
    if (handler == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'geofenceEvent' && call.arguments is Map) {
        await handler(Map<String, dynamic>.from(call.arguments as Map));
      }
    });
  }

  Future<void> registerRegion(GeofenceRegion region) {
    final validationError = region.validate();
    if (validationError != null) {
      throw ArgumentError.value(region, 'region', validationError);
    }
    return register(
      tripId: region.tripId,
      name: region.name,
      latitude: region.latitude,
      longitude: region.longitude,
      arrivalRadiusMeters: region.arrivalRadiusMeters,
      approachRadiusMeters: region.approachRadiusMeters,
    );
  }

  Future<void> register({
    required String tripId,
    required String name,
    required double latitude,
    required double longitude,
    required double arrivalRadiusMeters,
    required double approachRadiusMeters,
  }) async {
    await _channel.invokeMethod<void>('register', {
      'name': name,
      'tripId': tripId,
      'latitude': latitude,
      'longitude': longitude,
      'arrivalRadius': arrivalRadiusMeters,
      'approachRadius': approachRadiusMeters,
    });
  }

  Future<void> remove() async {
    await _channel.invokeMethod<void>('remove');
  }

  Future<bool> canUseFullScreenIntent() async =>
      await _channel.invokeMethod<bool>('canUseFullScreenIntent') ?? false;

  Future<void> openAlarmPresentationSettings() async {
    await _channel.invokeMethod<void>('openAlarmPresentationSettings');
  }

  Future<Map<String, dynamic>?> consumePendingEvent() async {
    final event = await _channel.invokeMapMethod<String, dynamic>(
      'consumePendingEvent',
    );
    return event;
  }

  Future<void> clearPendingEvent() async {
    await _channel.invokeMethod<void>('clearPendingEvent');
  }

  /// Reads the platform's current registration state. Returns null when the
  /// platform does not implement the query.
  Future<GeofenceStatus?> status() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('status');
      if (result == null) return null;
      return GeofenceStatus.fromMap(result);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (error) {
      log('Unable to read geofence status: $error', tag: 'GeofenceService');
      return null;
    }
  }

  /// Capability information used by the UI. Platforms that do not implement
  /// the channel are reported as unsupported rather than pretending success.
  Future<GeofenceCapability> capability() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'capability',
      );
      if (result == null) {
        return const GeofenceCapability(
          supported: true,
          fullScreenIntentSupported: false,
        );
      }
      return GeofenceCapability(
        supported: result['supported'] as bool? ?? true,
        fullScreenIntentSupported:
            result['fullScreenIntentSupported'] as bool? ?? false,
        maxMonitoredRegions: (result['maxMonitoredRegions'] as num?)?.toInt(),
        minimumRadiusMeters: (result['minimumRadiusMeters'] as num?)
            ?.toDouble(),
      );
    } on MissingPluginException {
      return const GeofenceCapability.unsupported();
    } on PlatformException catch (error) {
      log('Unable to read geofence capability: $error', tag: 'GeofenceService');
      return const GeofenceCapability(
        supported: true,
        fullScreenIntentSupported: false,
      );
    }
  }
}

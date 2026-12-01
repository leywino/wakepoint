import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/models/geofence.dart';
import 'package:wakepoint/services/geofence_service.dart';
import 'package:wakepoint/utils/exceptions.dart';
import 'package:wakepoint/utils/logger.dart';

part 'geofence_repository.g.dart';

/// Testable boundary around the platform geofencing channel.
abstract class GeofenceRepository {
  void setEventHandler(Future<void> Function(Map<String, dynamic>)? handler);

  Future<void> register({
    required String tripId,
    required String name,
    required double latitude,
    required double longitude,
    required double arrivalRadiusMeters,
    required double approachRadiusMeters,
  });

  Future<void> remove();

  Future<bool> canUseFullScreenIntent();

  Future<void> openAlarmPresentationSettings();

  /// Peeks at a native pending event without removing it. Dart must call
  /// [clearPendingEvent] only after it has safely created the alarm state, so a
  /// crash between reading and handling still replays on the next launch.
  Future<Map<String, dynamic>?> consumePendingEvent();

  /// Discards a native pending event after it has been handled by Dart, so a
  /// later cold start does not replay an arrival that already rang.
  Future<void> clearPendingEvent();

  Future<GeofenceCapability> capability();

  /// Native registration state used by diagnostics. Returns null when the
  /// platform cannot report it.
  Future<GeofenceStatus?> status();
}

extension GeofenceRepositoryTyped on GeofenceRepository {
  Future<void> registerRegion(GeofenceRegion region) {
    final validationError = region.validate();
    if (validationError != null) {
      throw GeofenceRegistrationException(validationError);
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
}

class MethodChannelGeofenceRepository implements GeofenceRepository {
  MethodChannelGeofenceRepository([GeofenceService? service])
    : _service = service ?? GeofenceService();

  final GeofenceService _service;

  @override
  void setEventHandler(Future<void> Function(Map<String, dynamic>)? handler) {
    _service.setEventHandler(handler);
  }

  @override
  Future<void> register({
    required String tripId,
    required String name,
    required double latitude,
    required double longitude,
    required double arrivalRadiusMeters,
    required double approachRadiusMeters,
  }) async {
    try {
      await _service.register(
        tripId: tripId,
        name: name,
        latitude: latitude,
        longitude: longitude,
        arrivalRadiusMeters: arrivalRadiusMeters,
        approachRadiusMeters: approachRadiusMeters,
      );
    } on PlatformException catch (error, stackTrace) {
      throw GeofenceRegistrationException(
        _registrationMessage(error),
        cause: error,
        stackTrace: stackTrace,
      );
    } on MissingPluginException catch (error, stackTrace) {
      throw GeofenceRegistrationException(
        'Geofencing is not available on this platform',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  String _registrationMessage(PlatformException error) {
    return switch (error.code) {
      'BACKGROUND_LOCATION_REQUIRED' =>
        'Allow background location to monitor your destination.',
      'LOCATION_REQUIRED' =>
        'Allow precise location to monitor your destination.',
      'REGION_LIMIT_REACHED' =>
        'iOS cannot monitor more destinations right now.',
      'MONITORING_UNAVAILABLE' =>
        'Destination monitoring is unavailable on this device.',
      _ => 'Unable to register the destination geofence',
    };
  }

  @override
  Future<void> remove() async {
    try {
      await _service.remove();
    } on PlatformException catch (error, stackTrace) {
      throw GeofenceRegistrationException(
        'Unable to remove the destination geofence',
        cause: error,
        stackTrace: stackTrace,
      );
    } on MissingPluginException catch (error, stackTrace) {
      throw GeofenceRegistrationException(
        'Geofencing is not available on this platform',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<bool> canUseFullScreenIntent() async {
    try {
      return await _service.canUseFullScreenIntent();
    } on MissingPluginException {
      // iOS has no full-screen-intent concept; continue with the trip.
      return true;
    } on PlatformException {
      return true;
    }
  }

  @override
  Future<void> openAlarmPresentationSettings() async {
    try {
      await _service.openAlarmPresentationSettings();
    } on PlatformException catch (error, stackTrace) {
      throw GeofenceRegistrationException(
        'Unable to open alarm presentation settings',
        cause: error,
        stackTrace: stackTrace,
      );
    } on MissingPluginException {
      // Not supported on this platform.
    }
  }

  @override
  Future<Map<String, dynamic>?> consumePendingEvent() async {
    try {
      return await _service.consumePendingEvent();
    } on MissingPluginException {
      return null;
    } on PlatformException catch (error) {
      log(
        'Unable to consume a pending geofence event: $error',
        tag: 'GeofenceRepository',
      );
      return null;
    }
  }

  @override
  Future<void> clearPendingEvent() async {
    try {
      await _service.clearPendingEvent();
    } on MissingPluginException {
      // Older native builds have no such method; nothing to clear.
    } on PlatformException catch (error) {
      log(
        'Unable to clear a pending geofence event: $error',
        tag: 'GeofenceRepository',
      );
    }
  }

  @override
  Future<GeofenceCapability> capability() => _service.capability();

  @override
  Future<GeofenceStatus?> status() => _service.status();
}

@Riverpod(keepAlive: true)
GeofenceRepository geofenceRepository(Ref ref) {
  return MethodChannelGeofenceRepository();
}

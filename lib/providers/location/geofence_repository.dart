import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/services/geofence_service.dart';
import 'package:wakepoint/utils/exceptions.dart';

part 'geofence_repository.g.dart';

/// Testable boundary around the Android geofencing channel.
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

  Future<Map<String, dynamic>?> consumePendingEvent();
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
        'Unable to register the destination geofence',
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
    }
  }
}

@Riverpod(keepAlive: true)
GeofenceRepository geofenceRepository(Ref ref) {
  return MethodChannelGeofenceRepository();
}

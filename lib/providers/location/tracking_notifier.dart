import 'package:fluttertoast/fluttertoast.dart';
import 'package:geolocator/geolocator.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/providers/alarm/alarm_notifier.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/providers/location/geofence_repository.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';
import 'package:wakepoint/providers/location/location_repository.dart';
import 'package:wakepoint/providers/location/location_state.dart';
import 'package:wakepoint/providers/location/tracking_state.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';
import 'package:wakepoint/services/notification_service.dart';
import 'package:wakepoint/utils/error_handler.dart';
import 'package:wakepoint/utils/exceptions.dart';
import 'package:wakepoint/utils/logger.dart';

part 'tracking_notifier.g.dart';

/// Owns the active trip lifecycle: starting/stopping monitoring, restoring a
/// trip after a cold start, and translating geofence events into alarms.
@Riverpod(keepAlive: true, name: 'trackingNotifierProvider')
class TrackingNotifier extends _$TrackingNotifier {
  @override
  TrackingState build() {
    final geofence = ref.watch(geofenceRepositoryProvider);
    geofence.setEventHandler(_handleGeofenceEvent);
    ref.onDispose(() => geofence.setEventHandler(null));

    ref.listen<SettingsState>(settingsNotifierProvider, _onSettingsChanged);
    // If the destination for the active trip disappears (or selection is
    // cleared), the trip can no longer be monitored.
    ref.listen<LocationState>(locationNotifierProvider, (previous, next) {
      if (state.isTracking && next.selectedLocation == null) {
        stopTracking();
      }
    });

    Future.microtask(() async {
      await _initializeNotifications();
      await _restoreActiveTrip();
    });

    return const TrackingState();
  }

  LocationRepository get _locationRepository =>
      ref.read(locationRepositoryProvider);
  GeofenceRepository get _geofence => ref.read(geofenceRepositoryProvider);
  NotificationService get _notifications =>
      ref.read(notificationServiceProvider);

  Future<void> _initializeNotifications() async {
    try {
      await _notifications.initialize(onStopTracking: stopTracking);
    } catch (error, stackTrace) {
      ErrorHandler.report(
        error,
        stackTrace: stackTrace,
        tag: 'TrackingNotifier',
      );
    }
  }

  Future<void> _restoreActiveTrip() async {
    String? activeTripId;
    try {
      activeTripId = _locationRepository.loadActiveTripId();
    } catch (error, stackTrace) {
      ErrorHandler.report(
        error,
        stackTrace: stackTrace,
        tag: 'TrackingNotifier',
      );
    }

    if (activeTripId != null) {
      final locations = ref.read(locationNotifierProvider).locations;
      final index = locations.indexWhere(
        (location) => _tripIdFor(location) == activeTripId,
      );
      if (index < 0) {
        await _clearActiveTripId();
      } else {
        final target = locations[index];
        ref.read(locationNotifierProvider.notifier).setSelectedLocation(index);
        try {
          await _registerGeofence(target);
          if (ref.read(settingsNotifierProvider).enablePersistentNotification) {
            await _safeShowTrackingNotification(target);
          }
          if (!ref.mounted) return;
          state = state.copyWith(isTracking: true, activeTripId: activeTripId);
        } catch (error, stackTrace) {
          ErrorHandler.report(
            error,
            stackTrace: stackTrace,
            tag: 'TrackingNotifier',
          );
          await _safeRemoveGeofence();
          await _clearActiveTripId();
        }
      }
    }

    try {
      final pendingEvent = await _geofence.consumePendingEvent();
      if (pendingEvent != null) await _handleGeofenceEvent(pendingEvent);
    } catch (error, stackTrace) {
      ErrorHandler.report(
        error,
        stackTrace: stackTrace,
        tag: 'TrackingNotifier',
      );
    }
  }

  Future<void> toggleTracking() async {
    if (state.isTracking) {
      await stopTracking();
      return;
    }
    if (state.isInitializing) return;
    final selected = ref.read(locationNotifierProvider).selectedLocation;
    if (selected == null) return;

    state = state.copyWith(isInitializing: true, errorMessage: null);
    final started = await _startTracking(selected);
    if (!started) {
      state = state.copyWith(isInitializing: false, isTracking: false);
      return;
    }

    final tripId = _tripIdFor(selected);
    await _locationRepository.saveActiveTripId(tripId);
    ref.read(tripNotifierProvider.notifier).startTrip(selected);
    if (ref.read(settingsNotifierProvider).enablePersistentNotification) {
      await _safeShowTrackingNotification(selected);
    }

    state = TrackingState(
      isTracking: true,
      activeTripId: tripId,
      lastKnownPosition: state.lastKnownPosition,
    );
  }

  Future<bool> _startTracking(LocationModel target) async {
    try {
      if (!await _geofence.canUseFullScreenIntent()) {
        await _geofence.openAlarmPresentationSettings();
        Fluttertoast.showToast(
          msg: 'Allow WakePoint alarm notifications and full-screen access, then start again.',
        );
        return false;
      }

      final position = await ref
          .read(locationServiceProvider)
          .getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      state = state.copyWith(lastKnownPosition: position);

      final effectiveRadius = _effectiveRadius(target);
      final distance = ref
          .read(locationServiceProvider)
          .calculateDistance(
            position.latitude,
            position.longitude,
            target.latitude,
            target.longitude,
          );

      if (distance <= effectiveRadius) {
        log(
          'Already inside geofence radius (${distance.toStringAsFixed(0)}m '
          '<= ${effectiveRadius.toStringAsFixed(0)}m). Blocking start.',
          tag: 'TrackingNotifier',
        );
        Fluttertoast.showToast(msg: msgAlreadyWithinRadius);
        return false;
      }

      final hasBackgroundPermission = await ref
          .read(locationServiceProvider)
          .ensureBackgroundPermission();
      if (!hasBackgroundPermission) {
        throw const LocationPermissionException(
          'Background location permission was not granted',
        );
      }

      await _registerGeofence(target);
      return true;
    } catch (error, stackTrace) {
      ErrorHandler.report(
        error,
        stackTrace: stackTrace,
        tag: 'TrackingNotifier',
      );
      Fluttertoast.showToast(msg: ErrorHandler.userMessage(error));
      return false;
    }
  }

  Future<void> stopTracking() async {
    final wasTracking = state.isTracking;
    final alarmWasActive = ref.read(alarmNotifierProvider).isActive;
    state = const TrackingState();

    await _clearActiveTripId();
    await _safeRemoveGeofence();
    try {
      await _notifications.cancelTrackingNotification();
      await _notifications.cancelAlarmNotification();
    } catch (error, stackTrace) {
      ErrorHandler.report(
        error,
        stackTrace: stackTrace,
        tag: 'TrackingNotifier',
      );
    }

    if (wasTracking) {
      await ref
          .read(tripNotifierProvider.notifier)
          .completeActiveTrip(alarmTriggered: alarmWasActive);
    }
    ref.read(alarmNotifierProvider.notifier).dismiss();
  }

  Future<void> _clearActiveTripId() async {
    try {
      await _locationRepository.saveActiveTripId(null);
    } catch (error, stackTrace) {
      ErrorHandler.report(
        error,
        stackTrace: stackTrace,
        tag: 'TrackingNotifier',
      );
    }
  }

  Future<void> _safeRemoveGeofence() async {
    try {
      await _geofence.remove();
    } catch (error, stackTrace) {
      ErrorHandler.report(
        error,
        stackTrace: stackTrace,
        tag: 'TrackingNotifier',
      );
    }
  }

  Future<void> _safeShowTrackingNotification(LocationModel target) async {
    try {
      await _notifications.showTrackingNotification(target);
    } catch (error, stackTrace) {
      ErrorHandler.report(
        error,
        stackTrace: stackTrace,
        tag: 'TrackingNotifier',
      );
    }
  }

  Future<void> _registerGeofence(LocationModel target) {
    final settings = ref.read(settingsNotifierProvider);
    final radius = _effectiveRadius(target);
    final approachRadius = settings.isNotificationThresholdEnabled
        ? settings.notificationDistanceThresholdKm * 1000 + radius
        : 0.0;
    return _geofence.register(
      tripId: _tripIdFor(target),
      name: target.name,
      latitude: target.latitude,
      longitude: target.longitude,
      arrivalRadiusMeters: radius,
      approachRadiusMeters: approachRadius,
    );
  }

  double _effectiveRadius(LocationModel target) =>
      target.radius < 100 ? 100.0 : target.radius;

  String _tripIdFor(LocationModel target) {
    return target.createdAt?.toIso8601String() ??
        state.activeTripId ??
        '${target.name}-${target.latitude}-${target.longitude}';
  }

  void _onSettingsChanged(SettingsState? previous, SettingsState next) {
    if (previous == null || !state.isTracking) return;
    final target = _activeTarget();
    if (target == null) return;

    final thresholdChanged =
        previous.isNotificationThresholdEnabled !=
            next.isNotificationThresholdEnabled ||
        previous.notificationDistanceThresholdKm !=
            next.notificationDistanceThresholdKm;
    if (thresholdChanged) {
      _registerGeofence(target)
          .catchError((Object error, StackTrace stackTrace) {
            ErrorHandler.report(
              error,
              stackTrace: stackTrace,
              tag: 'TrackingNotifier',
            );
          });
    }

    if (previous.enablePersistentNotification !=
        next.enablePersistentNotification) {
      if (next.enablePersistentNotification) {
        _safeShowTrackingNotification(target);
      } else {
        _notifications.cancelTrackingNotification().catchError(
          (Object error, StackTrace stackTrace) => ErrorHandler.report(
            error,
            stackTrace: stackTrace,
            tag: 'TrackingNotifier',
          ),
        );
      }
    }
  }

  LocationModel? _activeTarget() {
    final locations = ref.read(locationNotifierProvider).locations;
    final tripId = state.activeTripId;
    if (tripId != null) {
      for (final location in locations) {
        if (_tripIdFor(location) == tripId) return location;
      }
    }
    final selected = ref.read(locationNotifierProvider).selectedLocation;
    return selected;
  }

  Future<void> _handleGeofenceEvent(Map<String, dynamic> event) async {
    if (event['type'] != 'arrival') return;
    final tripId = event['tripId']?.toString();
    final name = event['name']?.toString();
    final locations = ref.read(locationNotifierProvider).locations;

    LocationModel? target;
    for (final location in locations) {
      if ((tripId != null && _tripIdFor(location) == tripId) ||
          (tripId == null && location.name == name)) {
        target = location;
        break;
      }
    }
    target ??= ref.read(locationNotifierProvider).selectedLocation;

    if (target == null) {
      log(
        'Received destination arrival without a saved destination.',
        tag: 'TrackingNotifier',
      );
      return;
    }
    ref.read(alarmNotifierProvider.notifier).trigger(target);
  }
}

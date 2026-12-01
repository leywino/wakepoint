import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geolocator/geolocator.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/models/geofence.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/providers/alarm/alarm_notifier.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/providers/location/geofence_repository.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';
import 'package:wakepoint/providers/location/location_repository.dart';
import 'package:wakepoint/providers/location/location_state.dart';
import 'package:wakepoint/providers/location/tracking_state.dart';
import 'package:wakepoint/providers/permissions/permission_repository.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';
import 'package:wakepoint/services/live_activity_service.dart';
import 'package:wakepoint/services/notification_service.dart';
import 'package:wakepoint/services/widget_service.dart';
import 'package:wakepoint/utils/error_handler.dart';
import 'package:wakepoint/utils/exceptions.dart';
import 'package:wakepoint/utils/logger.dart';
import 'package:wakepoint/utils/radius_calculator.dart';

part 'tracking_notifier.g.dart';

/// Owns the active trip lifecycle: starting/stopping monitoring, restoring a
/// trip after a cold start, and translating geofence events into alarms.
///
/// This is the single authoritative arrival path. Geofence events and any
/// future location-update path must call [_handleGeofenceEvent] rather than
/// triggering the alarm directly.
@Riverpod(keepAlive: true, name: 'trackingNotifierProvider')
class TrackingNotifier extends _$TrackingNotifier {
  bool _liveActivityStarted = false;
  StreamSubscription<Position>? _routeSubscription;
  final List<TripPoint> _routePoints = [];
  double _recordedDistanceMeters = 0;
  DateTime? _lastRoutePersistAt;
  final Completer<void> _ready = Completer<void>();
  Future<void>? _stopOperation;
  Future<void>? _startOperation;
  Future<void>? _registrationOperation;
  String? _restoringTripId;

  /// Trips for which this process has already presented an arrival alarm. The
  /// persisted `TripModel.alarmTriggered` flag is the durable guard; this set
  /// closes the window before that write completes and stops a re-delivered
  /// native event from ringing twice.
  final Set<String> _alarmsDelivered = <String>{};

  /// Completes after notification setup and persisted-trip restoration finish.
  /// Deep links arriving during a cold start wait for this so a stop action is
  /// not lost because tracking had not been restored yet.
  Future<void> waitUntilReady() => _ready.future;

  @override
  TrackingState build() {
    final geofence = ref.watch(geofenceRepositoryProvider);
    geofence.setEventHandler(_handleGeofenceEvent);
    ref.onDispose(() {
      geofence.setEventHandler(null);
      _routeSubscription?.cancel();
      if (!_ready.isCompleted) _ready.complete();
    });

    ref.listen<SettingsState>(settingsNotifierProvider, _onSettingsChanged);
    ref.listen<LocationState>(locationNotifierProvider, _onLocationsChanged);

    Future.microtask(() async {
      try {
        await _initializeNotifications();
        if (!ref.mounted) return;
        await _restoreActiveTrip();
      } finally {
        if (!_ready.isCompleted) _ready.complete();
      }
    });

    return const TrackingState();
  }

  LocationRepository get _locationRepository =>
      ref.read(locationRepositoryProvider);
  GeofenceRepository get _geofence => ref.read(geofenceRepositoryProvider);
  NotificationService get _notifications =>
      ref.read(notificationServiceProvider);
  WidgetService get _widget => ref.read(widgetServiceProvider);
  LiveActivityService get _liveActivity =>
      ref.read(liveActivityServiceProvider);

  Future<void> _initializeNotifications() async {
    try {
      await _notifications.initialize(
        onStopTracking: stopTracking,
        onAlarmNotificationTap: _onAlarmNotificationTap,
      );
    } catch (error, stackTrace) {
      ErrorHandler.report(
        error,
        stackTrace: stackTrace,
        tag: 'TrackingNotifier',
      );
    }
  }

  Future<void> _onAlarmNotificationTap() async {
    if (!ref.mounted) return;
    ref
        .read(alarmNotifierProvider.notifier)
        .checkSnoozeExpired(isTracking: state.isTracking);
  }

  Future<void> _restoreActiveTrip() async {
    if (!ref.mounted) return;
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

    final persistedTrip = ref.read(tripNotifierProvider).activeTrip;
    // Reconcile both halves of the persisted state. Older builds only stored
    // the destination id; newer builds also store the full active trip.
    activeTripId ??= persistedTrip?.destinationId;

    if (activeTripId != null) {
      final locations = ref.read(locationNotifierProvider).locations;
      final index = locations.indexWhere(
        (location) => location.stableId == activeTripId,
      );
      if (index < 0) {
        await _clearActiveTripId();
        if (!ref.mounted) return;
        final stale = ref.read(tripNotifierProvider).activeTrip;
        if (stale != null && stale.isActive) {
          await ref.read(tripNotifierProvider.notifier).cancelActiveTrip();
        }
      } else {
        final target = locations[index];
        // Set before registering: the platform may deliver an initial ENTER
        // immediately after `startMonitoring`/`addGeofences`, while
        // `state.isTracking` is still false.
        _restoringTripId = target.stableId;
        ref.read(locationNotifierProvider.notifier).setSelectedLocation(index);
        try {
          // Recreate the authoritative trip before registering. An initial
          // ENTER can arrive inside `register`, and the persisted
          // `alarmTriggered` guard needs an active trip to update.
          final trip = ref
              .read(tripNotifierProvider.notifier)
              .startTrip(target);
          await _registerGeofence(target);
          if (ref.read(settingsNotifierProvider).enablePersistentNotification) {
            await _safeShowTrackingNotification(target);
          }
          if (!ref.mounted) return;
          state = state.copyWith(isTracking: true, activeTripId: activeTripId);
          _startRouteRecording(existing: trip);
          unawaited(_syncPresence());
        } catch (error, stackTrace) {
          ErrorHandler.report(
            error,
            stackTrace: stackTrace,
            tag: 'TrackingNotifier',
          );
          await _safeRemoveGeofence();
          await _clearActiveTripId();
          final stale = ref.read(tripNotifierProvider).activeTrip;
          if (stale != null && stale.isActive) {
            await ref.read(tripNotifierProvider.notifier).cancelActiveTrip();
          }
          if (ref.mounted) {
            state = TrackingState(
              errorMessage: ErrorHandler.userMessage(error),
              errorKind: TrackingErrorKind.generic,
            );
          }
        }
      }
    }

    // Replay only after restoration has settled. Re-registration no longer
    // destroys the native pending event, so an arrival that happened while
    // this process was dead reaches _handleGeofenceEvent below.
    _restoringTripId = null;
    await _replayPendingEvents();
    if (!ref.mounted) return;

    _onAlarmNotificationTap();
    unawaited(_syncPresence());
  }

  /// Drains any events the platform buffered while Dart was not running.
  /// Bounded so a misbehaving native bridge cannot loop forever.
  Future<void> _replayPendingEvents() async {
    for (var attempt = 0; attempt < 5; attempt++) {
      final Map<String, dynamic>? pending;
      try {
        pending = await _geofence.consumePendingEvent();
      } catch (error, stackTrace) {
        ErrorHandler.report(
          error,
          stackTrace: stackTrace,
          tag: 'TrackingNotifier',
        );
        return;
      }
      if (pending == null) return;
      try {
        await _handleGeofenceEvent(pending);
        // Ignored events (malformed, stale trip, missing target) are still
        // acknowledged after being logged; only an exception keeps them for
        // a later retry.
        await _geofence.clearPendingEvent();
      } catch (error, stackTrace) {
        ErrorHandler.report(
          error,
          stackTrace: stackTrace,
          tag: 'TrackingNotifier',
        );
        return;
      }
      if (!ref.mounted) return;
    }
  }

  /// Starts or stops the active trip.
  ///
  /// Starts are serialized through [_startOperation] so a concurrent tap, deep
  /// link or notification action joins the in-flight transition instead of
  /// racing it. A stop requested while a start is running waits for the start
  /// to settle first, which prevents "registered then immediately removed but
  /// still shown as tracking" states.
  Future<void> toggleTracking() async {
    final pendingStop = _stopOperation;
    if (pendingStop != null) {
      await pendingStop;
      return;
    }
    final pendingStart = _startOperation;
    if (pendingStart != null) {
      await pendingStart;
      return;
    }
    if (state.isTracking) {
      await stopTracking();
      return;
    }
    if (state.isInitializing) return;
    final selected = ref.read(locationNotifierProvider).selectedLocation;
    if (selected == null) return;

    final operation = _beginStart(selected);
    _startOperation = operation;
    try {
      await operation;
    } finally {
      if (identical(_startOperation, operation)) _startOperation = null;
    }
  }

  Future<void> _beginStart(LocationModel selected) async {
    state = state.copyWith(
      isInitializing: true,
      errorMessage: null,
      errorKind: null,
    );
    final started = await _startTracking(selected);
    if (!ref.mounted) return;
    if (!started) {
      // Keep the failure visible; a start attempt that silently returns to an
      // idle card is how a half-asleep user misses the fact that no alarm
      // will ring.
      state = TrackingState(
        errorMessage: state.errorMessage,
        errorKind: state.errorKind,
      );
      return;
    }

    // The GPS fix can take a few seconds. If the selection or its geometry
    // changed while we waited, do not commit tracking against the old target.
    if (!_targetStillCurrent(selected)) {
      await _safeRemoveGeofence();
      if (ref.mounted) {
        state = const TrackingState(
          errorMessage:
              'Destination changed while starting. '
              'Start the trip again.',
          errorKind: TrackingErrorKind.generic,
        );
      }
      return;
    }

    // The native geofence is live from this point. Every persistence step
    // below must leave the app recoverable if it fails, otherwise the native
    // side would keep monitoring while the UI (and next cold start) believe no
    // trip exists.
    try {
      final tripId = _tripIdFor(selected);
      await _locationRepository.saveActiveTripId(tripId);
      if (!ref.mounted) return;
      ref.read(tripNotifierProvider.notifier).startTrip(selected);
      if (ref.read(settingsNotifierProvider).enablePersistentNotification) {
        await _safeShowTrackingNotification(selected);
      }
      if (!ref.mounted) return;

      state = TrackingState(
        isTracking: true,
        activeTripId: tripId,
        lastKnownPosition: state.lastKnownPosition,
      );
      _startRouteRecording();
      // Presentation is best-effort. Awaiting a widget/Live Activity channel
      // here would let a slow native reply delay — or block — a stop request.
      unawaited(_syncPresence());
    } catch (error, stackTrace) {
      ErrorHandler.report(
        error,
        stackTrace: stackTrace,
        tag: 'TrackingNotifier',
      );
      await _safeRemoveGeofence();
      await _clearActiveTripId();
      final stale = ref.read(tripNotifierProvider).activeTrip;
      if (stale != null && stale.isActive) {
        await ref.read(tripNotifierProvider.notifier).cancelActiveTrip();
      }
      if (ref.mounted) {
        state = TrackingState(
          errorMessage: ErrorHandler.userMessage(error),
          errorKind: TrackingErrorKind.generic,
        );
      }
    }
  }

  Future<bool> _startTracking(LocationModel target) async {
    try {
      final capability = await _geofence.capability();
      if (!capability.supported) {
        throw const GeofenceRegistrationException(
          'Destination monitoring is not available on this device',
        );
      }

      // Never leave a start spinning forever on a hostile GPS fix; a stop
      // request waits for this transition to settle.
      final position = await ref
          .read(locationServiceProvider)
          .getCurrentPosition(desiredAccuracy: LocationAccuracy.high)
          .timeout(
            kLocationFixTimeout,
            onTimeout: () => throw const LocationUnavailableException(
              'Timed out waiting for a location fix',
            ),
          );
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

      // A registered geofence whose alert is swallowed by the OS is worse
      // than no trip at all: the user believes they will be woken. Check the
      // notification permission before the geofence goes live.
      final notificationsEnabled = await ref
          .read(permissionsRepositoryProvider)
          .checkNotification();
      if (!notificationsEnabled) {
        throw const NotificationPermissionException(
          'Notification permission was not granted',
        );
      }

      await _registerGeofence(target);
      if (_requiresFullScreenIntent &&
          !await _geofence.canUseFullScreenIntent()) {
        // Full-screen access improves lock-screen presentation on Android,
        // but it is optional. Notifications are still delivered and the trip
        // must not be blocked just because this extra permission is denied.
        Fluttertoast.showToast(
          msg:
              'Trip started. Full-screen alarm access is off; a high-priority '
              'notification will still alert you.',
        );
      }
      return true;
    } catch (error, stackTrace) {
      ErrorHandler.report(
        error,
        stackTrace: stackTrace,
        tag: 'TrackingNotifier',
      );
      if (ref.mounted) {
        state = state.copyWith(
          errorMessage: ErrorHandler.userMessage(error),
          errorKind: error is NotificationPermissionException
              ? TrackingErrorKind.notificationPermission
              : TrackingErrorKind.generic,
        );
      }
      return false;
    }
  }

  /// Stops the active trip. Idempotent: overlapping callers share one cleanup
  /// operation, so trip history can never be completed twice.
  Future<void> stopTracking({bool recordCancellation = true}) {
    final pendingStart = _startOperation;
    if (pendingStart != null) {
      // Let the registration settle, then stop what it actually started.
      return pendingStart.whenComplete(
        () => stopTracking(recordCancellation: recordCancellation),
      );
    }
    final existing = _stopOperation;
    if (existing != null) return existing;
    final operation = _stopTracking(recordCancellation: recordCancellation);
    _stopOperation = operation;
    return operation.whenComplete(() {
      if (identical(_stopOperation, operation)) _stopOperation = null;
    });
  }

  Future<void> _stopTracking({required bool recordCancellation}) async {
    final wasTracking = state.isTracking;
    final alarmWasActive = ref.read(alarmNotifierProvider).isActive;
    final route = _routePoints.length > 1
        ? List<TripPoint>.unmodifiable(_routePoints)
        : null;
    final distance = route == null ? null : _recordedDistanceMeters;
    _stopRouteRecording();
    state = const TrackingState();

    // A settings/destination edit may have queued a re-registration. Let it
    // settle before removing, otherwise its `add` can land after our `remove`
    // and leave an orphan geofence while the UI claims nothing is monitored.
    // The guard inside `_reregisterGeofence` sees the reset state and skips any
    // operation that has not started yet.
    await _registrationOperation;

    await _clearActiveTripId();
    await _safeRemoveGeofence();
    // `remove` normally clears this natively; be explicit so a failed native
    // removal cannot replay a stale arrival on the next launch.
    await _geofence.clearPendingEvent();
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
      final notifier = ref.read(tripNotifierProvider.notifier);
      if (alarmWasActive) {
        await notifier.completeActiveTrip(
          alarmTriggered: true,
          distanceMeters: distance,
          route: route,
        );
      } else {
        await notifier.cancelActiveTrip(distanceMeters: distance, route: route);
      }
    }
    await ref.read(alarmNotifierProvider.notifier).dismiss();
    if (recordCancellation) unawaited(_syncPresence());
  }

  /// Called by screens when the app resumes, so a snoozed alarm that came due
  /// while the app was backgrounded is presented again.
  void checkSnoozeExpired() {
    ref
        .read(alarmNotifierProvider.notifier)
        .checkSnoozeExpired(isTracking: state.isTracking);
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
    try {
      await _geofence.clearPendingEvent();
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
    return _geofence.registerRegion(
      GeofenceRegion(
        tripId: _tripIdFor(target),
        name: target.name,
        latitude: target.latitude,
        longitude: target.longitude,
        arrivalRadiusMeters: radius,
        approachRadiusMeters: approachRadius,
      ),
    );
  }

  double _effectiveRadius(LocationModel target) =>
      effectiveArrivalRadius(target.radius);

  double? _lastRouteLatitude;
  double? _lastRouteLongitude;

  void _startRouteRecording({TripModel? existing}) {
    _routeSubscription?.cancel();
    _routeSubscription = null;
    _routePoints.clear();
    _recordedDistanceMeters = 0;
    _lastRouteLatitude = null;
    _lastRouteLongitude = null;
    _lastRoutePersistAt = null;

    if (!ref.read(settingsNotifierProvider).routeRecordingEnabled) return;

    final persistedRoute = existing?.route;
    if (persistedRoute != null && persistedRoute.isNotEmpty) {
      _routePoints.addAll(persistedRoute);
      _recordedDistanceMeters = existing?.distanceMeters ?? 0;
      final last = persistedRoute.last;
      _lastRouteLatitude = last.latitude;
      _lastRouteLongitude = last.longitude;
    } else {
      final initial = state.lastKnownPosition;
      if (initial != null) _appendRoutePosition(initial);
    }

    try {
      _routeSubscription = ref
          .read(locationServiceProvider)
          .positionStream()
          .listen(
            _onRoutePosition,
            onError: (Object error, StackTrace stackTrace) {
              log(
                'Route recording stream stopped: $error',
                tag: 'TrackingNotifier',
              );
            },
          );
    } catch (error, stackTrace) {
      // Route breadcrumbs are optional; never block the trip on the stream.
      ErrorHandler.report(
        error,
        stackTrace: stackTrace,
        tag: 'TrackingNotifier',
      );
    }
  }

  void _stopRouteRecording() {
    _routeSubscription?.cancel();
    _routeSubscription = null;
  }

  void _onRoutePosition(Position position) {
    if (!ref.mounted || !state.isTracking) return;
    if (!position.latitude.isFinite ||
        !position.longitude.isFinite ||
        position.latitude.abs() > 90 ||
        position.longitude.abs() > 180) {
      return;
    }
    _appendRoutePosition(position);
    final now = DateTime.now();
    final last = _lastRoutePersistAt;
    if (last != null && now.difference(last) < const Duration(seconds: 20)) {
      return;
    }
    _lastRoutePersistAt = now;
    ref
        .read(tripNotifierProvider.notifier)
        .updateActiveRoute(
          route: List<TripPoint>.of(_routePoints),
          distanceMeters: _recordedDistanceMeters,
        )
        .catchError((Object error, StackTrace stackTrace) {
          ErrorHandler.report(
            error,
            stackTrace: stackTrace,
            tag: 'TrackingNotifier',
          );
        });
  }

  void _appendRoutePosition(Position position) {
    final previousLat = _lastRouteLatitude;
    final previousLng = _lastRouteLongitude;
    if (previousLat != null && previousLng != null) {
      _recordedDistanceMeters += ref
          .read(locationServiceProvider)
          .calculateDistance(
            previousLat,
            previousLng,
            position.latitude,
            position.longitude,
          );
    }
    _routePoints.add(
      TripPoint(
        latitude: position.latitude,
        longitude: position.longitude,
        recordedAt: position.timestamp,
        accuracyMeters: position.accuracy.isFinite ? position.accuracy : null,
      ),
    );
    _lastRouteLatitude = position.latitude;
    _lastRouteLongitude = position.longitude;
  }

  bool get _requiresFullScreenIntent =>
      defaultTargetPlatform == TargetPlatform.android;

  bool _targetStillCurrent(LocationModel snapshot) {
    final selected = ref.read(locationNotifierProvider).selectedLocation;
    if (selected == null || selected.stableId != snapshot.stableId) {
      return false;
    }
    for (final location in ref.read(locationNotifierProvider).locations) {
      if (location.stableId != snapshot.stableId) continue;
      return location.name == snapshot.name &&
          location.latitude == snapshot.latitude &&
          location.longitude == snapshot.longitude &&
          location.radius == snapshot.radius;
    }
    return false;
  }

  String _tripIdFor(LocationModel target) => target.stableId;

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
      unawaited(_reregisterGeofence(target));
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

    if (previous.routeRecordingEnabled != next.routeRecordingEnabled) {
      if (next.routeRecordingEnabled) {
        _startRouteRecording(
          existing: ref.read(tripNotifierProvider).activeTrip,
        );
      } else {
        _stopRouteRecording();
      }
    }
  }

  /// Serializes re-registration requests so two quick settings or destination
  /// edits cannot interleave `remove` and `add` on the native side.
  Future<void> _reregisterGeofence(LocationModel target) {
    if (!state.isTracking) return Future<void>.value();
    final previous = _registrationOperation ?? Future<void>.value();
    final operation = previous.then((_) async {
      if (!ref.mounted || !state.isTracking) return;
      try {
        await _registerGeofence(target);
      } catch (error, stackTrace) {
        ErrorHandler.report(
          error,
          stackTrace: stackTrace,
          tag: 'TrackingNotifier',
        );
        Fluttertoast.showToast(
          msg: 'Could not update destination monitoring. Stop and restart the trip.',
        );
      }
    });
    _registrationOperation = operation.whenComplete(() {
      if (identical(_registrationOperation, operation)) {
        _registrationOperation = null;
      }
    });
    return _registrationOperation!;
  }

  /// Keeps the geofence aligned with the saved destination while tracking.
  /// Removing the selected destination, or clearing the selection, ends the
  /// trip so the UI never claims to monitor a destination that is gone.
  void _onLocationsChanged(LocationState? previous, LocationState next) {
    if (!state.isTracking) return;
    if (next.selectedLocation == null) {
      unawaited(stopTracking());
      return;
    }
    final target = _activeTarget();
    if (target == null) return;

    final previousMatches = previous?.locations.where(
      (location) => location.stableId == target.stableId,
    );
    final old = (previousMatches == null || previousMatches.isEmpty)
        ? null
        : previousMatches.first;
    if (old == null) return;

    final geometryChanged =
        old.latitude != target.latitude ||
        old.longitude != target.longitude ||
        old.radius != target.radius ||
        old.name != target.name;
    if (geometryChanged) unawaited(_reregisterGeofence(target));
  }

  LocationModel? _activeTarget() {
    final locations = ref.read(locationNotifierProvider).locations;
    final tripId = state.activeTripId;
    if (tripId != null) {
      for (final location in locations) {
        if (location.stableId == tripId) return location;
      }
    }
    final selected = ref.read(locationNotifierProvider).selectedLocation;
    return selected;
  }

  Future<void> _handleGeofenceEvent(Map<String, dynamic> raw) async {
    final event = GeofenceEvent.tryParse(raw);
    if (event == null) return;
    if (event.isError) {
      log(
        'Geofence error: ${event.message ?? 'unknown'}',
        tag: 'TrackingNotifier',
      );
      return;
    }

    final restoringTripId = _restoringTripId;
    final activeTripId = state.activeTripId ?? restoringTripId;
    if (activeTripId == null) {
      log(
        'Ignoring geofence event without an active destination.',
        tag: 'TrackingNotifier',
      );
      return;
    }
    if (event.tripId != null && event.tripId != activeTripId) {
      log(
        'Ignoring geofence event for ${event.tripId}; active trip is '
        '$activeTripId.',
        tag: 'TrackingNotifier',
      );
      return;
    }

    // During restoration the platform can deliver an immediate ENTER before
    // `isTracking` has been set. Treat that event as part of the trip being
    // restored instead of dropping the one arrival that matters.
    final tracking = state.isTracking || restoringTripId != null;

    if (event.isApproach) {
      if (!tracking) return;
      state = state.copyWith(
        isApproaching: true,
        lastEventDistanceMeters: event.distanceMeters,
        lastEventAt: event.timestamp,
      );
      unawaited(_syncPresence());
      return;
    }

    if (!event.isArrival) return;
    if (!tracking) {
      log(
        'Received destination arrival without an active trip.',
        tag: 'TrackingNotifier',
      );
      return;
    }
    final target = _activeTarget();
    if (target == null) {
      log(
        'Received destination arrival without a saved destination.',
        tag: 'TrackingNotifier',
      );
      return;
    }

    if (_hasDeliveredAlarm(activeTripId)) {
      log(
        'Ignoring a repeated arrival for trip $activeTripId; an alarm was '
        'already delivered.',
        tag: 'TrackingNotifier',
      );
      // Acknowledge the duplicate so it cannot be replayed on a cold start.
      await _geofence.clearPendingEvent();
      return;
    }

    _alarmsDelivered.add(activeTripId);
    state = state.copyWith(
      isApproaching: false,
      lastEventDistanceMeters: event.distanceMeters,
      lastEventAt: event.timestamp,
    );
    ref.read(alarmNotifierProvider.notifier).trigger(target);
    // Ack only after the alarm state exists, so a crash between the native
    // event and this point still replays the arrival on the next launch.
    await _geofence.clearPendingEvent();
    unawaited(_syncPresence());
  }

  /// True when this trip has already produced an alarm, either in this process
  /// or before a restart (`TripModel.alarmTriggered` is persisted).
  bool _hasDeliveredAlarm(String tripId) {
    if (_alarmsDelivered.contains(tripId)) return true;
    final trip = ref.read(tripNotifierProvider).activeTrip;
    if (trip == null || !trip.alarmTriggered) return false;
    return trip.destinationId == null || trip.destinationId == tripId;
  }

  Future<void> _syncPresence() async {
    if (!ref.mounted) return;
    final target = _activeTarget();
    final distance = state.hasFreshDistance
        ? state.lastEventDistanceMeters
        : null;
    final tracking = state.isTracking;
    final activeTripId = state.activeTripId;
    final isApproaching = state.isApproaching;
    final widget = _widget;
    final liveActivity = _liveActivity;

    await widget.update(
      isTracking: tracking,
      destinationName: target?.name,
      tripId: activeTripId,
      distanceMeters: distance,
      isApproaching: isApproaching,
      updatedAt: state.lastEventAt,
    );
    if (!ref.mounted) return;

    if (!tracking || target == null) {
      await liveActivity.end(tripId: activeTripId ?? '', completed: false);
      _liveActivityStarted = false;
      return;
    }

    final tripId = activeTripId ?? target.stableId;
    try {
      if (_liveActivityStarted) {
        await liveActivity.update(
          tripId: tripId,
          destinationName: target.name,
          distanceMeters: distance,
          isApproaching: isApproaching,
        );
      } else {
        await liveActivity.start(
          tripId: tripId,
          destinationName: target.name,
          distanceMeters: distance,
          isApproaching: isApproaching,
        );
        _liveActivityStarted = true;
      }
    } catch (error, stackTrace) {
      ErrorHandler.report(
        error,
        stackTrace: stackTrace,
        tag: 'TrackingNotifier',
      );
    }
  }
}

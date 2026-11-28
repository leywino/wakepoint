import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:wakepoint/models/geofence.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/providers/location/geofence_repository.dart';
import 'package:wakepoint/providers/location/location_repository.dart';
import 'package:wakepoint/providers/permissions/permission_repository.dart';
import 'package:wakepoint/providers/settings/settings_repository.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/providers/trip/trip_repository.dart';
import 'package:wakepoint/services/alarm_service.dart';
import 'package:wakepoint/services/location_service.dart';
import 'package:wakepoint/services/notification_service.dart';

Position testPosition({double latitude = 52.52, double longitude = 13.405}) {
  return Position(
    latitude: latitude,
    longitude: longitude,
    timestamp: DateTime(2026, 1, 1),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}

LocationModel testLocation({
  String name = 'Office',
  double latitude = 52.6,
  double longitude = 13.5,
  double radius = 150,
  DateTime? createdAt,
}) {
  return LocationModel(
    name: name,
    latitude: latitude,
    longitude: longitude,
    isEnabled: true,
    radius: radius,
    createdAt: createdAt ?? DateTime(2026, 1, 1, 8),
  );
}

class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository([SettingsState? initial])
    : state = initial ?? SettingsState.defaults();

  SettingsState state;
  int saveCount = 0;

  @override
  SettingsState load() => state;

  @override
  Future<void> save(SettingsState state) async {
    this.state = state;
    saveCount++;
  }
}

class FakeLocationRepository implements LocationRepository {
  FakeLocationRepository({List<LocationModel>? locations, this.activeTripId})
    : locations = List.of(locations ?? const []);

  List<LocationModel> locations;
  String? activeTripId;
  int saveCount = 0;

  @override
  List<LocationModel> loadLocations() => List.of(locations);

  @override
  Future<void> saveLocations(List<LocationModel> locations) async {
    this.locations = List.of(locations);
    saveCount++;
  }

  @override
  String? loadActiveTripId() => activeTripId;

  @override
  Future<void> saveActiveTripId(String? tripId) async {
    activeTripId = tripId;
  }

  @override
  Future<void> clear() async {
    locations = [];
    activeTripId = null;
  }
}

class FakeTripRepository implements TripRepository {
  FakeTripRepository([List<TripModel>? history, this.activeTrip])
    : history = List.of(history ?? const []);

  List<TripModel> history;
  TripModel? activeTrip;
  int saveCount = 0;

  @override
  List<TripModel> loadHistory() => List.of(history);

  @override
  Future<void> saveHistory(List<TripModel> trips) async {
    history = List.of(trips);
    saveCount++;
  }

  @override
  TripModel? loadActiveTrip() => activeTrip;

  @override
  Future<void> saveActiveTrip(TripModel? trip) async {
    activeTrip = trip;
  }

  @override
  Future<void> clear() async {
    history = [];
    activeTrip = null;
  }
}

class FakeGeofenceRepository implements GeofenceRepository {
  Future<void> Function(Map<String, dynamic>)? handler;
  Map<String, dynamic>? lastRegisterArgs;
  bool removed = false;
  bool fullScreenIntentAllowed = true;
  Map<String, dynamic>? pendingEvent;
  int registerCount = 0;
  int settingsOpenCount = 0;

  /// When set, [register] throws this after recording the call.
  Object? registerError;

  /// When set, [register] waits for this before returning so tests can
  /// interleave a stop with an in-flight start.
  Future<void>? registerGate;

  /// Runs inside [register], e.g. to simulate the platform delivering an
  /// initial ENTER immediately after registration.
  void Function()? onRegister;

  final List<Map<String, dynamic>> registrations = [];

  void emitArrival(Map<String, dynamic> event) => handler?.call(event);

  @override
  void setEventHandler(Future<void> Function(Map<String, dynamic>)? handler) {
    this.handler = handler;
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
    registerCount++;
    lastRegisterArgs = {
      'tripId': tripId,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'arrivalRadius': arrivalRadiusMeters,
      'approachRadius': approachRadiusMeters,
    };
    registrations.add(Map.of(lastRegisterArgs!));
    onRegister?.call();
    final gate = registerGate;
    if (gate != null) await gate;
    final error = registerError;
    if (error != null) throw error;
  }

  @override
  Future<void> remove() async {
    removed = true;
  }

  @override
  Future<bool> canUseFullScreenIntent() async => fullScreenIntentAllowed;

  @override
  Future<void> openAlarmPresentationSettings() async {
    settingsOpenCount++;
  }

  @override
  Future<Map<String, dynamic>?> consumePendingEvent() async => pendingEvent;

  @override
  Future<void> clearPendingEvent() async {
    pendingEvent = null;
    clearPendingCount++;
  }

  int clearPendingCount = 0;

  GeofenceStatus? statusValue;

  @override
  Future<GeofenceStatus?> status() async => statusValue;

  @override
  Future<GeofenceCapability> capability() async => const GeofenceCapability(
    supported: true,
    fullScreenIntentSupported: true,
    maxMonitoredRegions: 20,
    minimumRadiusMeters: 100,
  );
}

class FakeNotificationService implements NotificationService {
  bool initialized = false;
  LocationModel? shownTarget;
  bool cancelledTracking = false;
  bool cancelledAlarm = false;
  Future<void> Function()? onStopTracking;

  @override
  Future<void> initialize({
    required Future<void> Function() onStopTracking,
    Future<void> Function()? onAlarmNotificationTap,
  }) async {
    initialized = true;
    this.onStopTracking = onStopTracking;
  }

  @override
  Future<void> showTrackingNotification(LocationModel target) async {
    shownTarget = target;
  }

  @override
  Future<void> cancelTrackingNotification() async {
    cancelledTracking = true;
  }

  @override
  Future<void> cancelAlarmNotification() async {
    cancelledAlarm = true;
  }

  bool cancelledArrival = false;

  @override
  Future<void> cancelArrivalNotification() async {
    cancelledArrival = true;
  }

  DateTime? snoozeScheduledAt;
  Duration? lastSnoozeDelay;
  bool cancelledSnooze = false;

  @override
  Future<DateTime> scheduleSnooze({
    required LocationModel destination,
    required Duration delay,
  }) async {
    lastSnoozeDelay = delay;
    snoozeScheduledAt = DateTime.now().add(delay);
    return snoozeScheduledAt!;
  }

  @override
  Future<void> cancelSnooze() async {
    cancelledSnooze = true;
  }
}

class FakeLocationService extends LocationService {
  FakeLocationService({
    Position? position,
    this.backgroundPermission = true,
    this.permission = LocationPermission.always,
    this.positionError,
  }) : position = position ?? testPosition();

  Position position;
  bool backgroundPermission;
  LocationPermission permission;

  /// When set, [getCurrentPosition] throws it so tests can exercise the
  /// no-location-fix path.
  Object? positionError;
  LocationAccuracy? lastRequestedAccuracy;
  final StreamController<Position> _positions =
      StreamController<Position>.broadcast();

  /// Emits a breadcrumb as if the platform location stream produced it.
  void emitPosition(Position value) => _positions.add(value);

  void closePositionStream() => _positions.close();

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
    LocationAccuracy desiredAccuracy = LocationAccuracy.best,
  }) async {
    lastRequestedAccuracy = desiredAccuracy;
    if (positionError != null) throw positionError!;
    return position;
  }

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<bool> ensureBackgroundPermission() async => backgroundPermission;

  @override
  double calculateDistance(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }

  @override
  Stream<Position> positionStream({int distanceFilter = 30}) =>
      _positions.stream;
}

class FakeAlarmService extends AlarmService {
  int startCount = 0;
  int stopCount = 0;
  bool lastVibrationEnabled = false;
  int? lastDuration;
  AlarmSoundType? lastSoundType;
  List<int>? lastPattern;

  @override
  Future<void> startAlarm({
    required bool enableVibration,
    required int durationSeconds,
    required AlarmSoundType alarmSoundType,
    List<int>? vibrationPattern,
    List<int>? vibrationIntensities,
    Function? onAlarmEnd,
  }) async {
    startCount++;
    lastVibrationEnabled = enableVibration;
    lastDuration = durationSeconds;
    lastSoundType = alarmSoundType;
    lastPattern = vibrationPattern;
  }

  @override
  void stopAlarm() {
    stopCount++;
  }
}

class FakePermissionsRepository implements PermissionsRepository {
  FakePermissionsRepository({
    this.locationPermission = LocationPermission.denied,
    this.notificationGranted = false,
    this.batteryIgnored = false,
    this.overlayGranted = false,
    this.locationRequestResult = PermissionRequestResult.granted,
    this.notificationRequestResult = PermissionRequestResult.granted,
    this.batteryRequestResult = PermissionRequestResult.granted,
    this.overlayRequestResult = PermissionRequestResult.granted,
  });

  LocationPermission locationPermission;
  bool notificationGranted;
  bool batteryIgnored;
  bool overlayGranted;
  PermissionRequestResult locationRequestResult;
  PermissionRequestResult notificationRequestResult;
  PermissionRequestResult batteryRequestResult;
  PermissionRequestResult overlayRequestResult;
  bool settingsOpened = false;

  @override
  Future<LocationPermission> checkLocation() async => locationPermission;

  @override
  Future<bool> checkNotification() async => notificationGranted;

  @override
  Future<bool> checkBatteryOptimization() async => batteryIgnored;

  @override
  Future<bool> checkOverlay() async => overlayGranted;

  @override
  Future<PermissionRequestResult> requestLocationAlways() async {
    if (locationRequestResult == PermissionRequestResult.granted) {
      locationPermission = LocationPermission.always;
    }
    return locationRequestResult;
  }

  @override
  Future<PermissionRequestResult> requestNotification() async {
    if (notificationRequestResult == PermissionRequestResult.granted) {
      notificationGranted = true;
    }
    return notificationRequestResult;
  }

  @override
  Future<PermissionRequestResult> requestBatteryOptimization() async {
    if (batteryRequestResult == PermissionRequestResult.granted) {
      batteryIgnored = true;
    }
    return batteryRequestResult;
  }

  @override
  Future<PermissionRequestResult> requestOverlay() async {
    if (overlayRequestResult == PermissionRequestResult.granted) {
      overlayGranted = true;
    }
    return overlayRequestResult;
  }

  @override
  Future<bool> openAppSettingsPage() async {
    settingsOpened = true;
    return true;
  }
}

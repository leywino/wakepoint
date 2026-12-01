import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/providers/alarm/alarm_notifier.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/providers/location/geofence_repository.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';
import 'package:wakepoint/providers/location/location_repository.dart';
import 'package:wakepoint/providers/location/tracking_notifier.dart';
import 'package:wakepoint/providers/location/tracking_state.dart';
import 'package:wakepoint/providers/permissions/permission_repository.dart';
import 'package:wakepoint/providers/settings/settings_repository.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';
import 'package:wakepoint/providers/trip/trip_repository.dart';
import 'package:wakepoint/services/notification_service.dart';

import '../../helpers/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeLocationRepository locationRepository;
  late FakeTripRepository tripRepository;
  late FakeGeofenceRepository geofence;
  late FakeNotificationService notifications;
  late FakeLocationService locationService;
  late FakeSettingsRepository settingsRepository;
  late FakePermissionsRepository permissionsRepository;
  late ProviderContainer container;

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('PonnamKarthik/fluttertoast'),
          (call) async => true,
        );

    locationRepository = FakeLocationRepository();
    tripRepository = FakeTripRepository();
    geofence = FakeGeofenceRepository();
    notifications = FakeNotificationService();
    locationService = FakeLocationService(
      position: testPosition(latitude: 52.52, longitude: 13.405),
    );
    settingsRepository = FakeSettingsRepository();
    permissionsRepository = FakePermissionsRepository(
      notificationGranted: true,
    );

    container = ProviderContainer(
      overrides: [
        locationRepositoryProvider.overrideWithValue(locationRepository),
        tripRepositoryProvider.overrideWithValue(tripRepository),
        geofenceRepositoryProvider.overrideWithValue(geofence),
        notificationServiceProvider.overrideWithValue(notifications),
        locationServiceProvider.overrideWithValue(locationService),
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
        permissionsRepositoryProvider.overrideWithValue(permissionsRepository),
      ],
    );
    addTearDown(container.dispose);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('PonnamKarthik/fluttertoast'),
          null,
        );
  });

  Future<void> selectDestination() async {
    final locations = container.read(locationNotifierProvider.notifier);
    await locations.addLocation(
      testLocation(name: 'Office', latitude: 52.6, longitude: 13.5),
    );
    locations.setSelectedLocation(0);
  }

  test('restores no active trip on a clean start', () async {
    final notifier = container.read(trackingNotifierProvider.notifier);
    await notifier.waitUntilReady();

    expect(container.read(trackingNotifierProvider).isTracking, isFalse);
    expect(notifications.initialized, isTrue);
  });

  test('restores a persisted active trip before deep links run', () async {
    final destination = testLocation(name: 'Home')..id = 'dest-restored';
    locationRepository.locations = [destination];
    locationRepository.activeTripId = 'dest-restored';
    tripRepository.activeTrip = TripModel(
      id: 'trip-restored',
      destinationId: 'dest-restored',
      destinationName: 'Home',
      latitude: destination.latitude,
      longitude: destination.longitude,
      startedAt: DateTime(2026, 1, 1, 9),
    );

    final notifier = container.read(trackingNotifierProvider.notifier);
    await notifier.waitUntilReady();

    final state = container.read(trackingNotifierProvider);
    expect(state.isTracking, isTrue);
    expect(state.activeTripId, 'dest-restored');
    expect(geofence.registerCount, 1);
    expect(
      container.read(tripNotifierProvider).activeTrip?.id,
      'trip-restored',
    );
  });

  test('starts tracking and registers the geofence', () async {
    await selectDestination();

    await container.read(trackingNotifierProvider.notifier).toggleTracking();

    final state = container.read(trackingNotifierProvider);
    expect(state.isTracking, isTrue);
    expect(state.isInitializing, isFalse);
    expect(state.currentPosition, locationService.position);
    expect(geofence.registerCount, 1);
    expect(geofence.lastRegisterArgs?['name'], 'Office');
    expect(locationRepository.activeTripId, isNotNull);
    expect(notifications.shownTarget?.name, 'Office');
    expect(
      container.read(tripNotifierProvider).activeTrip?.destinationName,
      'Office',
    );
  });

  test('passes the approach radius when the threshold is enabled', () async {
    settingsRepository.state = const SettingsState(
      isNotificationThresholdEnabled: true,
      notificationDistanceThresholdKm: 10,
    );
    await selectDestination();

    await container.read(trackingNotifierProvider.notifier).toggleTracking();

    expect(geofence.lastRegisterArgs?['arrivalRadius'], 150.0);
    expect(geofence.lastRegisterArgs?['approachRadius'], 10150.0);
  });

  test('blocks starting when background permission is missing', () async {
    locationService.backgroundPermission = false;
    await selectDestination();

    await container.read(trackingNotifierProvider.notifier).toggleTracking();

    final state = container.read(trackingNotifierProvider);
    expect(state.isTracking, isFalse);
    expect(state.isInitializing, isFalse);
    expect(geofence.registerCount, 0);
  });

  test(
    'refuses to start when notifications are off and clears it on retry',
    () async {
      permissionsRepository.notificationGranted = false;
      await selectDestination();

      await container.read(trackingNotifierProvider.notifier).toggleTracking();

      final denied = container.read(trackingNotifierProvider);
      expect(denied.isTracking, isFalse);
      expect(denied.isInitializing, isFalse);
      expect(denied.errorKind, TrackingErrorKind.notificationPermission);
      expect(denied.errorMessage, isNotNull);
      expect(geofence.registerCount, 0);

      permissionsRepository.notificationGranted = true;
      await container.read(trackingNotifierProvider.notifier).toggleTracking();

      final recovered = container.read(trackingNotifierProvider);
      expect(recovered.isTracking, isTrue);
      expect(recovered.errorKind, isNull);
      expect(recovered.errorMessage, isNull);
      expect(geofence.registerCount, 1);
    },
  );

  test(
    'stopTracking removes geofence, clears persistence and records history',
    () async {
      await selectDestination();
      final notifier = container.read(trackingNotifierProvider.notifier);
      await notifier.toggleTracking();

      await notifier.stopTracking();

      expect(container.read(trackingNotifierProvider).isTracking, isFalse);
      expect(locationRepository.activeTripId, isNull);
      expect(geofence.removed, isTrue);
      expect(notifications.cancelledTracking, isTrue);
      expect(notifications.cancelledAlarm, isTrue);
      expect(container.read(tripNotifierProvider).history, hasLength(1));
    },
  );

  test('disposing the container removes the geofence event handler', () async {
    final localGeofence = FakeGeofenceRepository();
    final localContainer = ProviderContainer(
      overrides: [
        locationRepositoryProvider.overrideWithValue(locationRepository),
        tripRepositoryProvider.overrideWithValue(tripRepository),
        geofenceRepositoryProvider.overrideWithValue(localGeofence),
        notificationServiceProvider.overrideWithValue(notifications),
        locationServiceProvider.overrideWithValue(locationService),
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
      ],
    );
    localContainer.read(trackingNotifierProvider);
    await Future<void>.delayed(Duration.zero);
    expect(localGeofence.handler, isNotNull);

    localContainer.dispose();

    expect(localGeofence.handler, isNull);
  });

  test('arrival events trigger the alarm provider', () async {
    await selectDestination();
    await container.read(trackingNotifierProvider.notifier).toggleTracking();
    final tripId = geofence.lastRegisterArgs?['tripId'];

    geofence.emitArrival({
      'type': 'arrival',
      'tripId': tripId,
      'name': 'Office',
    });
    await Future<void>.delayed(Duration.zero);

    expect(container.read(alarmNotifierProvider).isActive, isTrue);
    expect(container.read(alarmNotifierProvider).destination?.name, 'Office');
  });

  test('overlapping stop requests record trip history once', () async {
    await selectDestination();
    final notifier = container.read(trackingNotifierProvider.notifier);
    await notifier.toggleTracking();

    final first = notifier.stopTracking();
    final second = notifier.stopTracking(recordCancellation: false);
    await Future.wait([first, second]);

    expect(container.read(tripNotifierProvider).history, hasLength(1));
    expect(container.read(trackingNotifierProvider).isTracking, isFalse);
  });

  test('overlapping start requests register one geofence', () async {
    await selectDestination();
    final notifier = container.read(trackingNotifierProvider.notifier);

    await Future.wait([notifier.toggleTracking(), notifier.toggleTracking()]);

    expect(geofence.registerCount, 1);
    expect(container.read(trackingNotifierProvider).isTracking, isTrue);
  });

  test('ignores arrival events from a different trip', () async {
    await selectDestination();
    await container.read(trackingNotifierProvider.notifier).toggleTracking();

    geofence.emitArrival({
      'type': 'arrival',
      'tripId': 'another-trip',
      'name': 'Office',
    });
    await Future<void>.delayed(Duration.zero);

    expect(container.read(alarmNotifierProvider).isActive, isFalse);
  });

  test('route recording is opt-in and accumulates breadcrumbs', () async {
    settingsRepository.state = const SettingsState(routeRecordingEnabled: true);
    await selectDestination();
    final notifier = container.read(trackingNotifierProvider.notifier);
    await notifier.toggleTracking();

    locationService.emitPosition(
      testPosition(latitude: 52.521, longitude: 13.406),
    );
    locationService.emitPosition(
      testPosition(latitude: 52.522, longitude: 13.407),
    );
    await Future<void>.delayed(Duration.zero);

    final active = container.read(tripNotifierProvider).activeTrip!;
    expect(active.route.length, greaterThanOrEqualTo(2));
    expect(active.distanceMeters, greaterThan(0));

    await notifier.stopTracking();

    final history = container.read(tripNotifierProvider).history.single;
    expect(history.route.length, greaterThanOrEqualTo(2));
    expect(history.distanceMeters, greaterThan(0));
  });

  test('replays an arrival captured while the process was dead', () async {
    final destination = testLocation(name: 'Home')..id = 'dest-restored';
    locationRepository.locations = [destination];
    locationRepository.activeTripId = 'dest-restored';
    tripRepository.activeTrip = TripModel(
      id: 'trip-restored',
      destinationId: 'dest-restored',
      destinationName: 'Home',
      latitude: destination.latitude,
      longitude: destination.longitude,
      startedAt: DateTime(2026, 1, 1, 9),
    );
    geofence.pendingEvent = {
      'type': 'arrival',
      'tripId': 'dest-restored',
      'name': 'Home',
    };

    final notifier = container.read(trackingNotifierProvider.notifier);
    await notifier.waitUntilReady();
    await Future<void>.delayed(Duration.zero);

    expect(container.read(alarmNotifierProvider).isActive, isTrue);
    // The native copy is acknowledged so the next cold start cannot ring again.
    expect(geofence.pendingEvent, isNull);
    expect(geofence.clearPendingCount, greaterThan(0));
  });

  test('acknowledges a pending event that cannot be applied', () async {
    geofence.pendingEvent = {
      'type': 'arrival',
      'tripId': 'stale-trip',
      'name': 'Gone',
    };

    final notifier = container.read(trackingNotifierProvider.notifier);
    await notifier.waitUntilReady();
    await Future<void>.delayed(Duration.zero);

    expect(container.read(alarmNotifierProvider).isActive, isFalse);
    expect(geofence.pendingEvent, isNull);
    expect(geofence.clearPendingCount, greaterThan(0));
  });

  test(
    'an arrival delivered during restoration still raises the alarm',
    () async {
      final destination = testLocation(name: 'Home')..id = 'dest-restored';
      locationRepository.locations = [destination];
      locationRepository.activeTripId = 'dest-restored';
      tripRepository.activeTrip = TripModel(
        id: 'trip-restored',
        destinationId: 'dest-restored',
        destinationName: 'Home',
        latitude: destination.latitude,
        longitude: destination.longitude,
        startedAt: DateTime(2026, 1, 1, 9),
      );
      // Simulates INITIAL_TRIGGER_ENTER arriving before restoration finishes.
      geofence.onRegister = () => geofence.emitArrival({
        'type': 'arrival',
        'tripId': 'dest-restored',
        'name': 'Home',
      });

      final notifier = container.read(trackingNotifierProvider.notifier);
      await notifier.waitUntilReady();
      await Future<void>.delayed(Duration.zero);

      expect(container.read(alarmNotifierProvider).isActive, isTrue);
      expect(container.read(trackingNotifierProvider).isTracking, isTrue);
      expect(
        container.read(tripNotifierProvider).activeTrip?.alarmTriggered,
        isTrue,
      );
    },
  );

  test('a repeated arrival for the same trip does not ring twice', () async {
    await selectDestination();
    await container.read(trackingNotifierProvider.notifier).toggleTracking();
    final tripId = geofence.lastRegisterArgs?['tripId'];

    geofence.emitArrival({
      'type': 'arrival',
      'tripId': tripId,
      'name': 'Office',
    });
    await Future<void>.delayed(Duration.zero);
    expect(container.read(alarmNotifierProvider).isActive, isTrue);

    await container.read(alarmNotifierProvider.notifier).dismiss();
    geofence.emitArrival({
      'type': 'arrival',
      'tripId': tripId,
      'name': 'Office',
    });
    await Future<void>.delayed(Duration.zero);

    expect(container.read(alarmNotifierProvider).isActive, isFalse);
  });

  test('a stop during start leaves no orphaned geofence or trip', () async {
    await selectDestination();
    final gate = Completer<void>();
    geofence.registerGate = gate.future;
    final notifier = container.read(trackingNotifierProvider.notifier);

    final start = notifier.toggleTracking();
    await Future<void>.delayed(Duration.zero);
    final stop = notifier.stopTracking();
    gate.complete();
    await Future.wait([start, stop]);

    expect(container.read(trackingNotifierProvider).isTracking, isFalse);
    expect(locationRepository.activeTripId, isNull);
    expect(geofence.removed, isTrue);
  });

  test('a failed geofence registration leaves the app idle', () async {
    geofence.registerError = StateError('registration failed');
    await selectDestination();

    await container.read(trackingNotifierProvider.notifier).toggleTracking();

    expect(container.read(trackingNotifierProvider).isTracking, isFalse);
    expect(locationRepository.activeTripId, isNull);
    expect(tripRepository.activeTrip, isNull);
    expect(tripRepository.history, isEmpty);
  });

  test('starts monitoring when full-screen access is denied', () async {
    geofence.fullScreenIntentAllowed = false;
    await selectDestination();

    await container.read(trackingNotifierProvider.notifier).toggleTracking();

    expect(container.read(trackingNotifierProvider).isTracking, isTrue);
    expect(geofence.registerCount, 1);
    expect(geofence.settingsOpenCount, 0);
  });

  test('moving the active destination re-registers the geofence', () async {
    await selectDestination();
    await container.read(trackingNotifierProvider.notifier).toggleTracking();
    final location = container.read(locationNotifierProvider).locations.single;

    await container
        .read(locationNotifierProvider.notifier)
        .editLocationByStableId(
          location.stableId,
          location.copyWith(latitude: 52.7, longitude: 13.6),
        );
    await Future<void>.delayed(Duration.zero);

    expect(geofence.registerCount, 2);
    expect(geofence.registrations.last['latitude'], 52.7);
  });

  test('a queued re-registration cannot outlive a stop', () async {
    await selectDestination();
    final notifier = container.read(trackingNotifierProvider.notifier);
    await notifier.toggleTracking();
    final location = container.read(locationNotifierProvider).locations.single;

    final gate = Completer<void>();
    geofence.registerGate = gate.future;
    await container
        .read(locationNotifierProvider.notifier)
        .editLocationByStableId(
          location.stableId,
          location.copyWith(latitude: 52.7, longitude: 13.6),
        );
    await Future<void>.delayed(Duration.zero);

    final stop = notifier.stopTracking();
    gate.complete();
    await stop;

    expect(container.read(trackingNotifierProvider).isTracking, isFalse);
    expect(geofence.removed, isTrue);
    expect(locationRepository.activeTripId, isNull);
  });

  test('a destination change during start cancels the start safely', () async {
    await selectDestination();
    final gate = Completer<void>();
    geofence.registerGate = gate.future;
    final notifier = container.read(trackingNotifierProvider.notifier);

    final start = notifier.toggleTracking();
    await Future<void>.delayed(Duration.zero);

    final locations = container.read(locationNotifierProvider.notifier);
    await locations.addLocation(
      testLocation(name: 'Other', latitude: 48.1, longitude: 11.5),
    );
    locations.setSelectedLocation(1);

    gate.complete();
    await start;

    expect(container.read(trackingNotifierProvider).isTracking, isFalse);
    expect(geofence.removed, isTrue);
    expect(locationRepository.activeTripId, isNull);
  });

  test('route recording stays off by default', () async {
    await selectDestination();
    final notifier = container.read(trackingNotifierProvider.notifier);
    await notifier.toggleTracking();

    locationService.emitPosition(
      testPosition(latitude: 52.521, longitude: 13.406),
    );
    await Future<void>.delayed(Duration.zero);
    await notifier.stopTracking();

    final history = container.read(tripNotifierProvider).history.single;
    expect(history.route, isEmpty);
    expect(history.distanceMeters, isNull);
  });
}

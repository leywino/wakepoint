import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/providers/alarm/alarm_notifier.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/providers/location/geofence_repository.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';
import 'package:wakepoint/providers/location/location_repository.dart';
import 'package:wakepoint/providers/location/tracking_notifier.dart';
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

    container = ProviderContainer(
      overrides: [
        locationRepositoryProvider.overrideWithValue(locationRepository),
        tripRepositoryProvider.overrideWithValue(tripRepository),
        geofenceRepositoryProvider.overrideWithValue(geofence),
        notificationServiceProvider.overrideWithValue(notifications),
        locationServiceProvider.overrideWithValue(locationService),
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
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
    container.read(trackingNotifierProvider);
    await Future<void>.delayed(Duration.zero);

    expect(container.read(trackingNotifierProvider).isTracking, isFalse);
    expect(notifications.initialized, isTrue);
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
}

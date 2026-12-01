import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/providers/location/geofence_repository.dart';
import 'package:wakepoint/providers/location/location_repository.dart';
import 'package:wakepoint/providers/permissions/permission_repository.dart';
import 'package:wakepoint/providers/settings/settings_repository.dart';
import 'package:wakepoint/providers/trip/trip_repository.dart';
import 'package:wakepoint/services/notification_service.dart';

import 'fakes.dart';

/// Builds the standard override list internally so callers do not need to
/// reference Riverpod's non-exported `Override` type.
ProviderContainer createTestContainer({
  FakeSettingsRepository? settingsRepository,
  FakeLocationRepository? locationRepository,
  FakeTripRepository? tripRepository,
  FakeGeofenceRepository? geofenceRepository,
  FakeNotificationService? notificationService,
  FakeLocationService? locationService,
  FakePermissionsRepository? permissionsRepository,
  FakeAlarmService? alarmService,
  SharedPreferences? prefs,
}) {
  final overrides = [
    if (prefs != null) sharedPreferencesProvider.overrideWithValue(prefs),
    settingsRepositoryProvider.overrideWithValue(
      settingsRepository ?? FakeSettingsRepository(),
    ),
    locationRepositoryProvider.overrideWithValue(
      locationRepository ?? FakeLocationRepository(),
    ),
    tripRepositoryProvider.overrideWithValue(
      tripRepository ?? FakeTripRepository(),
    ),
    geofenceRepositoryProvider.overrideWithValue(
      geofenceRepository ?? FakeGeofenceRepository(),
    ),
    notificationServiceProvider.overrideWithValue(
      notificationService ?? FakeNotificationService(),
    ),
    locationServiceProvider.overrideWithValue(
      locationService ?? FakeLocationService(),
    ),
    permissionsRepositoryProvider.overrideWithValue(
      permissionsRepository ??
          FakePermissionsRepository(notificationGranted: true),
    ),
    alarmServiceProvider.overrideWithValue(alarmService ?? FakeAlarmService()),
  ];
  return ProviderContainer(overrides: overrides);
}

Widget wrapScreen(
  Widget home, {
  FakeSettingsRepository? settingsRepository,
  FakeLocationRepository? locationRepository,
  FakeTripRepository? tripRepository,
  FakeGeofenceRepository? geofenceRepository,
  FakeNotificationService? notificationService,
  FakeLocationService? locationService,
  FakePermissionsRepository? permissionsRepository,
  FakeAlarmService? alarmService,
  SharedPreferences? prefs,
}) {
  final overrides = [
    if (prefs != null) sharedPreferencesProvider.overrideWithValue(prefs),
    settingsRepositoryProvider.overrideWithValue(
      settingsRepository ?? FakeSettingsRepository(),
    ),
    locationRepositoryProvider.overrideWithValue(
      locationRepository ?? FakeLocationRepository(),
    ),
    tripRepositoryProvider.overrideWithValue(
      tripRepository ?? FakeTripRepository(),
    ),
    geofenceRepositoryProvider.overrideWithValue(
      geofenceRepository ?? FakeGeofenceRepository(),
    ),
    notificationServiceProvider.overrideWithValue(
      notificationService ?? FakeNotificationService(),
    ),
    locationServiceProvider.overrideWithValue(
      locationService ?? FakeLocationService(),
    ),
    permissionsRepositoryProvider.overrideWithValue(
      permissionsRepository ??
          FakePermissionsRepository(notificationGranted: true),
    ),
    alarmServiceProvider.overrideWithValue(alarmService ?? FakeAlarmService()),
  ];
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true),
      home: home,
    ),
  );
}

void mockToastChannel() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('PonnamKarthik/fluttertoast'),
        (call) async => true,
      );
}

void clearToastChannel() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('PonnamKarthik/fluttertoast'),
        null,
      );
}

void mockPermissionChannel({int status = 0}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('flutter.baseflow.com/permissions/methods'),
        (call) async {
          if (call.method == 'checkPermissionStatus') return status;
          if (call.method == 'openAppSettings') return true;
          if (call.method == 'requestPermissions') return <int, int>{};
          return null;
        },
      );
}

void clearPermissionChannel() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('flutter.baseflow.com/permissions/methods'),
        null,
      );
}

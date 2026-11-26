import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wakepoint/providers/permissions/permission_notifier.dart';
import 'package:wakepoint/providers/permissions/permission_repository.dart';
import 'package:wakepoint/providers/permissions/permission_state.dart';
import 'package:wakepoint/providers/settings/settings_repository.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakePermissionsRepository permissionsRepository;
  late FakeSettingsRepository settingsRepository;
  late ProviderContainer container;

  setUp(() {
    permissionsRepository = FakePermissionsRepository();
    settingsRepository = FakeSettingsRepository();
    container = ProviderContainer(
      overrides: [
        permissionsRepositoryProvider.overrideWithValue(permissionsRepository),
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
      ],
    );
    addTearDown(container.dispose);
  });

  Future<PermissionState> waitForBuild() =>
      container.read(permissionNotifierProvider.future);

  test(
    'reports authorization only when location and notifications are on',
    () async {
      permissionsRepository
        ..locationPermission = LocationPermission.always
        ..notificationGranted = true;

      final state = await waitForBuild();

      expect(state.isAuthorized, isTrue);
      expect(state.locationGranted, isTrue);
      expect(state.notificationGranted, isTrue);
    },
  );

  test('while-in-use location access is not considered authorized', () async {
    permissionsRepository
      ..locationPermission = LocationPermission.whileInUse
      ..notificationGranted = true;

    final state = await waitForBuild();

    expect(state.locationGranted, isFalse);
    expect(state.isAuthorized, isFalse);
  });

  test('requestLocation refreshes the state after granting', () async {
    await waitForBuild();

    final result = await container
        .read(permissionNotifierProvider.notifier)
        .requestLocation();

    expect(result, PermissionRequestResult.granted);
    expect(
      container.read(permissionNotifierProvider).requireValue.locationGranted,
      isTrue,
    );
  });

  test('requestNotification refreshes the state after granting', () async {
    await waitForBuild();

    await container
        .read(permissionNotifierProvider.notifier)
        .requestNotification();

    expect(
      container
          .read(permissionNotifierProvider)
          .requireValue
          .notificationGranted,
      isTrue,
    );
  });

  test('requestBatteryOptimization refreshes the state', () async {
    await waitForBuild();

    await container
        .read(permissionNotifierProvider.notifier)
        .requestBatteryOptimization();

    expect(
      container
          .read(permissionNotifierProvider)
          .requireValue
          .batteryOptimizationIgnored,
      isTrue,
    );
  });

  test(
    'granting the overlay permission enables the overlay alarm setting',
    () async {
      await waitForBuild();

      await container
          .read(permissionNotifierProvider.notifier)
          .requestOverlay();

      expect(settingsRepository.state.useOverlayAlarmFeature, isTrue);
    },
  );

  test('returns permanently denied results for the UI to handle', () async {
    permissionsRepository.locationRequestResult =
        PermissionRequestResult.permanentlyDenied;
    await waitForBuild();

    final result = await container
        .read(permissionNotifierProvider.notifier)
        .requestLocation();

    expect(result, PermissionRequestResult.permanentlyDenied);
  });

  test('refresh picks up permission changes made outside the app', () async {
    await waitForBuild();
    permissionsRepository
      ..locationPermission = LocationPermission.always
      ..notificationGranted = true;

    await container.read(permissionNotifierProvider.notifier).refresh();

    expect(
      container.read(permissionNotifierProvider).requireValue.isAuthorized,
      isTrue,
    );
  });
}

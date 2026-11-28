import 'package:geolocator/geolocator.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/providers/permissions/permission_repository.dart';
import 'package:wakepoint/providers/permissions/permission_state.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/utils/error_handler.dart';
import 'package:wakepoint/utils/logger.dart';

part 'permission_notifier.g.dart';

@Riverpod(keepAlive: true, name: 'permissionNotifierProvider')
class PermissionNotifier extends _$PermissionNotifier {
  @override
  Future<PermissionState> build() => _check();

  PermissionsRepository get _repository =>
      ref.read(permissionsRepositoryProvider);

  Future<PermissionState> _check() async {
    final results = await Future.wait<Object>([
      _repository.checkLocation(),
      _repository.checkNotification(),
      _repository.checkBatteryOptimization(),
      _repository.checkOverlay(),
    ]);

    return PermissionState(
      locationPermission: results[0] as LocationPermission,
      notificationGranted: results[1] as bool,
      batteryOptimizationIgnored: results[2] as bool,
      overlayGranted: results[3] as bool,
    );
  }

  Future<void> refresh() async {
    try {
      state = AsyncData(await _check());
    } catch (error, stackTrace) {
      ErrorHandler.report(
        error,
        stackTrace: stackTrace,
        tag: 'PermissionNotifier',
      );
      state = AsyncError(error, stackTrace);
    }
  }

  Future<PermissionRequestResult> requestLocation() async {
    final result = await _repository.requestLocationAlways();
    log(
      'Location permission result: ${result.name}',
      tag: 'PermissionNotifier',
    );
    await refresh();
    return result;
  }

  Future<PermissionRequestResult> requestNotification() async {
    final result = await _repository.requestNotification();
    log(
      'Notification permission result: ${result.name}',
      tag: 'PermissionNotifier',
    );
    await refresh();
    return result;
  }

  Future<PermissionRequestResult> requestBatteryOptimization() async {
    final result = await _repository.requestBatteryOptimization();
    log('Battery permission result: ${result.name}', tag: 'PermissionNotifier');
    await refresh();
    return result;
  }

  Future<PermissionRequestResult> requestOverlay() async {
    final result = await _repository.requestOverlay();
    if (result == PermissionRequestResult.granted) {
      await ref
          .read(settingsNotifierProvider.notifier)
          .setUseOverlayAlarmFeature(true);
    }
    await refresh();
    return result;
  }

  Future<bool> openAppSettingsPage() => _repository.openAppSettingsPage();
}

import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'permission_repository.g.dart';

enum PermissionRequestResult { granted, denied, permanentlyDenied }

/// Testable boundary around the platform permission APIs.
abstract class PermissionsRepository {
  Future<LocationPermission> checkLocation();

  Future<PermissionRequestResult> requestLocationAlways();

  Future<bool> checkNotification();

  Future<PermissionRequestResult> requestNotification();

  Future<bool> checkBatteryOptimization();

  Future<PermissionRequestResult> requestBatteryOptimization();

  Future<bool> checkOverlay();

  Future<PermissionRequestResult> requestOverlay();

  Future<bool> openAppSettingsPage();
}

class PlatformPermissionsRepository implements PermissionsRepository {
  @override
  Future<LocationPermission> checkLocation() => Geolocator.checkPermission();

  @override
  Future<PermissionRequestResult> requestLocationAlways() async {
    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.always) {
      return PermissionRequestResult.granted;
    }
    if (permission == LocationPermission.deniedForever) {
      return PermissionRequestResult.permanentlyDenied;
    }

    if (permission == LocationPermission.whileInUse) {
      final alwaysStatus = await Permission.locationAlways.request();
      if (alwaysStatus.isGranted) return PermissionRequestResult.granted;
      return alwaysStatus.isPermanentlyDenied
          ? PermissionRequestResult.permanentlyDenied
          : PermissionRequestResult.denied;
    }

    return PermissionRequestResult.denied;
  }

  @override
  Future<bool> checkNotification() => Permission.notification.isGranted;

  @override
  Future<PermissionRequestResult> requestNotification() async {
    final status = await Permission.notification.request();
    return _resultFrom(status);
  }

  @override
  Future<bool> checkBatteryOptimization() =>
      Permission.ignoreBatteryOptimizations.isGranted;

  @override
  Future<PermissionRequestResult> requestBatteryOptimization() async {
    final status = await Permission.ignoreBatteryOptimizations.request();
    return _resultFrom(status);
  }

  @override
  Future<bool> checkOverlay() => Permission.systemAlertWindow.isGranted;

  @override
  Future<PermissionRequestResult> requestOverlay() async {
    final status = await Permission.systemAlertWindow.request();
    return _resultFrom(status);
  }

  @override
  Future<bool> openAppSettingsPage() => openAppSettings();

  PermissionRequestResult _resultFrom(PermissionStatus status) {
    if (status.isGranted) return PermissionRequestResult.granted;
    if (status.isPermanentlyDenied) {
      return PermissionRequestResult.permanentlyDenied;
    }
    return PermissionRequestResult.denied;
  }
}

@Riverpod(keepAlive: true)
PermissionsRepository permissionsRepository(Ref ref) {
  return PlatformPermissionsRepository();
}

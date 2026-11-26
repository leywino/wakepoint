import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:geolocator/geolocator.dart';

part 'permission_state.freezed.dart';

@freezed
abstract class PermissionState with _$PermissionState {
  const PermissionState._();

  const factory PermissionState({
    @Default(LocationPermission.denied) LocationPermission locationPermission,
    @Default(false) bool notificationGranted,
    @Default(false) bool batteryOptimizationIgnored,
    @Default(false) bool overlayGranted,
  }) = _PermissionState;

  bool get locationGranted => locationPermission == LocationPermission.always;

  bool get isAuthorized => locationGranted && notificationGranted;
}

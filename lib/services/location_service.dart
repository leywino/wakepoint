import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wakepoint/utils/exceptions.dart';

class LocationService {
  Position? _currentPosition;

  Position? get currentPosition => _currentPosition;

  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
    LocationAccuracy desiredAccuracy = LocationAccuracy.best,
  }) async {
    try {
      final settings =
          locationSettings ?? LocationSettings(accuracy: desiredAccuracy);
      _currentPosition = await Geolocator.getCurrentPosition(
        locationSettings: settings,
      );
      return _currentPosition!;
    } catch (error, stackTrace) {
      throw LocationUnavailableException(
        'Unable to determine the current position',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Returns the permission that currently governs location access.
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  /// Ensures WakePoint may read location in the background. Requests the
  /// "always" permission when the app currently only has "while in use".
  Future<bool> ensureBackgroundPermission() async {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.always) return true;

    if (permission == LocationPermission.deniedForever) return false;

    if (permission == LocationPermission.denied) {
      final requested = await Geolocator.requestPermission();
      if (requested == LocationPermission.always) return true;
      if (requested == LocationPermission.deniedForever) return false;
    }

    final backgroundPermission = await Permission.locationAlways.request();
    return backgroundPermission.isGranted;
  }

  Future<bool> checkPermissions() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  double calculateDistance(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }

  /// Continuous position updates are only used when the user explicitly opts
  /// into route breadcrumbs. Geofence events remain the authoritative arrival
  /// mechanism; this stream is never required for alarms.
  Stream<Position> positionStream({int distanceFilter = 30}) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilter,
      ),
    );
  }

  Future<String> formatDistance({required double distance}) async {
    if (distance >= 1000) {
      return '${(distance / 1000).toStringAsFixed(1)} km';
    } else {
      return '${distance.toStringAsFixed(0)} m';
    }
  }
}

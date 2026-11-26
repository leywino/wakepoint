import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/utils/exceptions.dart';
import 'package:wakepoint/utils/logger.dart';

part 'location_repository.g.dart';

const String _savedLocationsKey = 'saved_locations';
const String _activeTripKey = 'active_trip_created_at';

/// Persistence boundary for saved destinations and the currently active trip.
abstract class LocationRepository {
  List<LocationModel> loadLocations();

  Future<void> saveLocations(List<LocationModel> locations);

  String? loadActiveTripId();

  Future<void> saveActiveTripId(String? tripId);
}

class SharedPreferencesLocationRepository implements LocationRepository {
  SharedPreferencesLocationRepository(this._prefs);

  final SharedPreferences _prefs;

  @override
  List<LocationModel> loadLocations() {
    try {
      final saved = _prefs.getString(_savedLocationsKey);
      if (saved == null) return [];
      return (jsonDecode(saved) as List)
          .map((e) => LocationModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (error, stackTrace) {
      // Keep the app usable if stored JSON is corrupt.
      log('Unable to read saved locations: $error', tag: 'LocationRepository');
      log(stackTrace.toString(), tag: 'LocationRepository');
      return [];
    }
  }

  @override
  Future<void> saveLocations(List<LocationModel> locations) async {
    try {
      final encoded = jsonEncode(locations.map((e) => e.toJson()).toList());
      await _prefs.setString(_savedLocationsKey, encoded);
    } catch (error, stackTrace) {
      throw StorageException(
        'Unable to save destinations',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  String? loadActiveTripId() {
    try {
      return _prefs.getString(_activeTripKey);
    } catch (error, stackTrace) {
      throw StorageException(
        'Unable to read the active trip',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> saveActiveTripId(String? tripId) async {
    try {
      if (tripId == null) {
        await _prefs.remove(_activeTripKey);
      } else {
        await _prefs.setString(_activeTripKey, tripId);
      }
    } catch (error, stackTrace) {
      throw StorageException(
        'Unable to update the active trip',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }
}

@Riverpod(keepAlive: true)
LocationRepository locationRepository(Ref ref) {
  return SharedPreferencesLocationRepository(
    ref.watch(sharedPreferencesProvider),
  );
}

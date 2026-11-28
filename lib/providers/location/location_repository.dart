import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/services/storage_keys.dart';
import 'package:wakepoint/utils/exceptions.dart';
import 'package:wakepoint/utils/id_generator.dart';
import 'package:wakepoint/utils/logger.dart';

part 'location_repository.g.dart';

const String _savedLocationsKey = kSavedLocationsKey;
const String _activeTripKey = kActiveLocationTripKey;

/// Bump when the shape of the stored locations document changes. The reader
/// keeps accepting the legacy bare-list format indefinitely.
const int kLocationsSchemaVersion = 2;

/// Persistence boundary for saved destinations and the currently active trip.
abstract class LocationRepository {
  List<LocationModel> loadLocations();

  Future<void> saveLocations(List<LocationModel> locations);

  String? loadActiveTripId();

  Future<void> saveActiveTripId(String? tripId);

  Future<void> clear();
}

class SharedPreferencesLocationRepository implements LocationRepository {
  SharedPreferencesLocationRepository(this._prefs);

  final SharedPreferences _prefs;

  @override
  List<LocationModel> loadLocations() {
    try {
      final saved = _prefs.getString(_savedLocationsKey);
      if (saved == null) return [];
      final decoded = jsonDecode(saved);
      final rawLocations = _extractLocations(decoded);
      final locations = <LocationModel>[];
      for (final raw in rawLocations) {
        if (raw is! Map) continue;
        try {
          locations.add(
            _withStableId(
              LocationModel.fromJson(Map<String, dynamic>.from(raw)),
            ),
          );
        } catch (error) {
          // Skip only the broken record; keep every other destination.
          log(
            'Skipping an unreadable saved destination: $error',
            tag: 'LocationRepository',
          );
        }
      }
      return locations;
    } catch (error, stackTrace) {
      // Keep the app usable if stored JSON is corrupt.
      log('Unable to read saved locations: $error', tag: 'LocationRepository');
      log(stackTrace.toString(), tag: 'LocationRepository');
      return [];
    }
  }

  List<Object?> _extractLocations(Object? decoded) {
    if (decoded is List) return decoded; // schema v1 (legacy)
    if (decoded is Map) {
      final version = decoded['schemaVersion'];
      if (version is int && version > kLocationsSchemaVersion) {
        log(
          'Saved locations use a newer schema ($version); reading what we can.',
          tag: 'LocationRepository',
        );
      }
      final locations = decoded['locations'];
      if (locations is List) return locations;
    }
    return const [];
  }

  LocationModel _withStableId(LocationModel location) {
    if (location.id != null && location.id!.isNotEmpty) return location;
    return location.copyWith(id: generateId());
  }

  @override
  Future<void> saveLocations(List<LocationModel> locations) async {
    try {
      final normalized = locations
          .map(_withStableId)
          .map((location) => location.toJson())
          .toList();
      final encoded = jsonEncode({
        'schemaVersion': kLocationsSchemaVersion,
        'locations': normalized,
      });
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

  @override
  Future<void> clear() async {
    try {
      await _prefs.remove(_savedLocationsKey);
      await _prefs.remove(_activeTripKey);
    } catch (error, stackTrace) {
      throw StorageException(
        'Unable to clear saved destinations',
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

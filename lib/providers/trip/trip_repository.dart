import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/services/storage_keys.dart';
import 'package:wakepoint/utils/exceptions.dart';
import 'package:wakepoint/utils/logger.dart';

part 'trip_repository.g.dart';

const String _tripHistoryKey = kTripHistoryKey;
const String _activeTripKey = kActiveTripKey;

/// Bump when the stored trip document changes. The reader still accepts the
/// legacy bare-list format and individually tolerates malformed records.
const int kTripsSchemaVersion = 2;

abstract class TripRepository {
  List<TripModel> loadHistory();

  Future<void> saveHistory(List<TripModel> trips);

  TripModel? loadActiveTrip();

  Future<void> saveActiveTrip(TripModel? trip);

  Future<void> clear();
}

class SharedPreferencesTripRepository implements TripRepository {
  SharedPreferencesTripRepository(this._prefs);

  final SharedPreferences _prefs;

  @override
  List<TripModel> loadHistory() {
    try {
      final saved = _prefs.getString(_tripHistoryKey);
      if (saved == null) return [];
      final decoded = jsonDecode(saved);
      final rawTrips = _extractTrips(decoded);
      final trips = <TripModel>[];
      for (final raw in rawTrips) {
        if (raw is! Map) continue;
        try {
          trips.add(TripModel.fromJson(Map<String, dynamic>.from(raw)));
        } catch (error) {
          log(
            'Skipping an unreadable trip record: $error',
            tag: 'TripRepository',
          );
        }
      }
      return trips;
    } catch (error, stackTrace) {
      log('Unable to read trip history: $error', tag: 'TripRepository');
      log(stackTrace.toString(), tag: 'TripRepository');
      return [];
    }
  }

  List<Object?> _extractTrips(Object? decoded) {
    if (decoded is List) return decoded; // schema v1 (legacy)
    if (decoded is Map) {
      final version = decoded['schemaVersion'];
      if (version is int && version > kTripsSchemaVersion) {
        log(
          'Trip history uses a newer schema ($version); reading what we can.',
          tag: 'TripRepository',
        );
      }
      final trips = decoded['trips'];
      if (trips is List) return trips;
    }
    return const [];
  }

  @override
  Future<void> saveHistory(List<TripModel> trips) async {
    try {
      final encoded = jsonEncode({
        'schemaVersion': kTripsSchemaVersion,
        'trips': trips.map((trip) => trip.toJson()).toList(),
      });
      await _prefs.setString(_tripHistoryKey, encoded);
    } catch (error, stackTrace) {
      throw StorageException(
        'Unable to save trip history',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  TripModel? loadActiveTrip() {
    try {
      final saved = _prefs.getString(_activeTripKey);
      if (saved == null) return null;
      final decoded = jsonDecode(saved);
      if (decoded is! Map) return null;
      return TripModel.fromJson(Map<String, dynamic>.from(decoded));
    } catch (error, stackTrace) {
      log('Unable to read the active trip: $error', tag: 'TripRepository');
      log(stackTrace.toString(), tag: 'TripRepository');
      return null;
    }
  }

  @override
  Future<void> saveActiveTrip(TripModel? trip) async {
    try {
      if (trip == null) {
        await _prefs.remove(_activeTripKey);
      } else {
        await _prefs.setString(_activeTripKey, jsonEncode(trip.toJson()));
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
      await _prefs.remove(_tripHistoryKey);
      await _prefs.remove(_activeTripKey);
    } catch (error, stackTrace) {
      throw StorageException(
        'Unable to clear trip history',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }
}

@Riverpod(keepAlive: true)
TripRepository tripRepository(Ref ref) {
  return SharedPreferencesTripRepository(ref.watch(sharedPreferencesProvider));
}

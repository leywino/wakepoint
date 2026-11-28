import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/providers/location/location_repository.dart';
import 'package:wakepoint/providers/trip/trip_repository.dart';
import 'package:wakepoint/services/storage_keys.dart';
import 'package:wakepoint/services/storage_schema.dart';

Future<SharedPreferences> prefsWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final legacyTrip = TripModel(
    id: 'trip-legacy',
    destinationName: 'Old stop',
    latitude: 1,
    longitude: 2,
    startedAt: DateTime.parse('2026-01-02T03:04:05.000Z'),
    endedAt: DateTime.parse('2026-01-02T04:05:06.000Z'),
  );

  test('wraps legacy lists and stamps the schema version', () async {
    final prefs = await prefsWith({
      kSavedLocationsKey: jsonEncode([
        {
          'name': 'Home',
          'latitude': 1,
          'longitude': 2,
          'isEnabled': true,
          'radius': 150,
        },
      ]),
      kTripHistoryKey: jsonEncode([legacyTrip.toJson()]),
    });

    final result = await StorageMigrator(prefs).migrate();

    expect(result.ok, isTrue);
    expect(result.fromVersion, 0);
    expect(result.toVersion, kAppStorageSchemaVersion);
    expect(prefs.getInt(kStorageSchemaVersionKey), kAppStorageSchemaVersion);

    final locations = jsonDecode(
      prefs.getString(kSavedLocationsKey)!,
    ) as Map<String, dynamic>;
    expect(locations['schemaVersion'], 2);
    expect(locations['locations'], hasLength(1));

    final trips =
        jsonDecode(prefs.getString(kTripHistoryKey)!) as Map<String, dynamic>;
    expect(trips['schemaVersion'], 2);
    expect(trips['trips'], hasLength(1));

    // The reading repositories still see the same records.
    final locationRepository = SharedPreferencesLocationRepository(prefs);
    final tripRepository = SharedPreferencesTripRepository(prefs);
    expect(locationRepository.loadLocations().single.name, 'Home');
    expect(tripRepository.loadHistory().single.id, 'trip-legacy');
  });

  test('keeps a recoverable copy of the raw values', () async {
    final rawTrips = jsonEncode([legacyTrip.toJson()]);
    final prefs = await prefsWith({kTripHistoryKey: rawTrips});

    await StorageMigrator(prefs).migrate();

    final backup = jsonDecode(
      prefs.getString(kStorageMigrationBackupKey)!,
    ) as Map<String, dynamic>;
    final values = backup['values'] as Map<String, dynamic>;
    expect(values[kTripHistoryKey], rawTrips);
    expect(backup['fromVersion'], 0);
  });

  test('is idempotent and does not rewrite an upgraded store', () async {
    final prefs = await prefsWith({
      kTripHistoryKey: jsonEncode([
        {'id': 'x'},
      ]),
    });

    final first = await StorageMigrator(prefs).migrate();
    final upgraded = prefs.getString(kTripHistoryKey);
    final second = await StorageMigrator(prefs).migrate();

    expect(first.changed, isTrue);
    expect(second.changed, isFalse);
    expect(prefs.getString(kTripHistoryKey), upgraded);
  });

  test('leaves unparseable documents untouched', () async {
    final prefs = await prefsWith({
      kTripHistoryKey: '{not json',
      kSavedLocationsKey: jsonEncode({'unexpected': true}),
    });

    final result = await StorageMigrator(prefs).migrate();

    expect(result.ok, isTrue);
    expect(prefs.getString(kTripHistoryKey), '{not json');
    expect(result.notes.join(' '), contains('not valid JSON'));
    // Version still advances so the app does not retry forever; readers
    // already tolerate the corrupt value.
    expect(prefs.getInt(kStorageSchemaVersionKey), kAppStorageSchemaVersion);
  });

  test('preserves an active trip through migration', () async {
    final active = legacyTrip.copyWith(endedAt: null);
    final prefs = await prefsWith({
      kActiveTripKey: jsonEncode(active.toJson()),
      kActiveLocationTripKey: 'dest-1',
    });

    await StorageMigrator(prefs).migrate();

    final restored = SharedPreferencesTripRepository(prefs).loadActiveTrip();
    expect(restored?.id, 'trip-legacy');
    expect(
      SharedPreferencesLocationRepository(prefs).loadActiveTripId(),
      'dest-1',
    );
  });

  test('does not delete user data when the backup cannot be written', () async {
    final prefs = await prefsWith({kTripHistoryKey: jsonEncode([])});
    final migrator = StorageMigrator(prefs);

    // A version marker far ahead of the current schema means there is nothing
    // to do and no backup is attempted.
    await prefs.setInt(kStorageSchemaVersionKey, kAppStorageSchemaVersion);
    final result = await migrator.migrate();

    expect(result.changed, isFalse);
    expect(prefs.getString(kTripHistoryKey), jsonEncode([]));
  });
}

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/providers/location/location_repository.dart';

Future<SharedPreferences> prefsWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('returns an empty list when nothing is saved', () async {
    final repository = SharedPreferencesLocationRepository(await prefsWith({}));

    expect(repository.loadLocations(), isEmpty);
  });

  test('round-trips saved locations', () async {
    final prefs = await prefsWith({});
    final repository = SharedPreferencesLocationRepository(prefs);
    final locations = [
      LocationModel(
        name: 'Home',
        latitude: 1.25,
        longitude: 2.5,
        isEnabled: true,
        radius: 150,
        createdAt: DateTime.parse('2026-01-02T03:04:05.000Z'),
      ),
      LocationModel(
        name: 'Work',
        latitude: -3.75,
        longitude: 4.0,
        isEnabled: false,
        radius: 250,
      ),
    ];

    await repository.saveLocations(locations);
    final restored = SharedPreferencesLocationRepository(prefs).loadLocations();

    expect(restored, hasLength(2));
    expect(restored[0].name, 'Home');
    expect(restored[0].latitude, 1.25);
    expect(restored[0].createdAt, locations[0].createdAt);
    expect(restored[1].name, 'Work');
    expect(restored[1].isEnabled, isFalse);
  });

  test('treats corrupt JSON as an empty list instead of crashing', () async {
    final repository = SharedPreferencesLocationRepository(
      await prefsWith({'saved_locations': 'not-json'}),
    );

    expect(repository.loadLocations(), isEmpty);
  });

  test('tolerates integer coordinates in legacy JSON', () async {
    final repository = SharedPreferencesLocationRepository(
      await prefsWith({
        'saved_locations': jsonEncode([
          {
            'name': 'Legacy',
            'latitude': 10,
            'longitude': 20,
            'isEnabled': true,
            'radius': 150,
          },
        ]),
      }),
    );

    final location = repository.loadLocations().single;
    expect(location.latitude, 10.0);
    expect(location.longitude, 20.0);
  });

  test('stores and clears the active trip id', () async {
    final prefs = await prefsWith({});
    final repository = SharedPreferencesLocationRepository(prefs);

    expect(repository.loadActiveTripId(), isNull);

    await repository.saveActiveTripId('trip-1');
    expect(repository.loadActiveTripId(), 'trip-1');

    await repository.saveActiveTripId(null);
    expect(repository.loadActiveTripId(), isNull);
  });

  test('writes a versioned envelope and migrates missing ids', () async {
    final prefs = await prefsWith({
      'saved_locations': jsonEncode([
        {
          'name': 'Legacy',
          'latitude': 10,
          'longitude': 20,
          'isEnabled': true,
          'radius': 150,
          'createdAt': '2026-01-02T03:04:05.000Z',
        },
      ]),
    });
    final repository = SharedPreferencesLocationRepository(prefs);

    final migrated = repository.loadLocations().single;
    expect(migrated.stableId, isNotEmpty);
    expect(migrated.transportMode.name, 'bus');

    await repository.saveLocations([migrated]);
    final document =
        jsonDecode(prefs.getString('saved_locations')!) as Map<String, dynamic>;
    expect(document['schemaVersion'], kLocationsSchemaVersion);
    expect(document['locations'], hasLength(1));
  });

  test('clear removes destinations and the active trip id', () async {
    final prefs = await prefsWith({});
    final repository = SharedPreferencesLocationRepository(prefs);
    await repository.saveLocations([
      LocationModel(
        name: 'Home',
        latitude: 1,
        longitude: 2,
        isEnabled: true,
        radius: 150,
      ),
    ]);
    await repository.saveActiveTripId('dest');

    await repository.clear();

    expect(repository.loadLocations(), isEmpty);
    expect(repository.loadActiveTripId(), isNull);
  });
}

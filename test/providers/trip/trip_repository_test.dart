import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/providers/trip/trip_repository.dart';

Future<SharedPreferences> prefsWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  TripModel trip(String id) => TripModel(
    id: id,
    destinationName: 'Stop $id',
    latitude: 1,
    longitude: 2,
    startedAt: DateTime.parse('2026-01-02T03:04:05.000Z'),
    endedAt: DateTime.parse('2026-01-02T04:05:06.000Z'),
    alarmTriggered: true,
  );

  test('returns an empty history when nothing is saved', () async {
    final repository = SharedPreferencesTripRepository(await prefsWith({}));

    expect(repository.loadHistory(), isEmpty);
  });

  test('round-trips trip history', () async {
    final prefs = await prefsWith({});
    final repository = SharedPreferencesTripRepository(prefs);

    await repository.saveHistory([trip('a'), trip('b')]);
    final restored = SharedPreferencesTripRepository(prefs).loadHistory();

    expect(restored, hasLength(2));
    expect(restored.first, trip('a'));
    expect(restored.last, trip('b'));
  });

  test('tolerates corrupt JSON without crashing', () async {
    final repository = SharedPreferencesTripRepository(
      await prefsWith({'trip_history': '{invalid'}),
    );

    expect(repository.loadHistory(), isEmpty);
  });

  test('tolerates an invalid endedAt value', () async {
    final repository = SharedPreferencesTripRepository(
      await prefsWith({
        'trip_history': jsonEncode([
          {
            'id': 'x',
            'destinationName': 'Dest',
            'latitude': 1,
            'longitude': 2,
            'startedAt': '2026-01-02T03:04:05.000Z',
            'endedAt': 'bad-date',
            'alarmTriggered': false,
          },
        ]),
      }),
    );

    final restored = repository.loadHistory().single;
    expect(restored.id, 'x');
    expect(restored.endedAt, isNull);
  });

  test('writes a versioned envelope', () async {
    final prefs = await prefsWith({});
    final repository = SharedPreferencesTripRepository(prefs);

    await repository.saveHistory([trip('a')]);
    final document =
        jsonDecode(prefs.getString('trip_history')!) as Map<String, dynamic>;

    expect(document['schemaVersion'], kTripsSchemaVersion);
    expect(document['trips'], hasLength(1));
  });

  test('stores, loads and clears the active trip', () async {
    final prefs = await prefsWith({});
    final repository = SharedPreferencesTripRepository(prefs);

    expect(repository.loadActiveTrip(), isNull);

    final active = TripModel(
      id: 'active',
      destinationId: 'dest',
      destinationName: 'Active stop',
      latitude: 1,
      longitude: 2,
      startedAt: DateTime.parse('2026-01-02T03:04:05.000Z'),
    );
    await repository.saveActiveTrip(active);
    expect(repository.loadActiveTrip(), active);

    await repository.clear();
    expect(repository.loadActiveTrip(), isNull);
    expect(repository.loadHistory(), isEmpty);
  });

  test('accepts the legacy bare-list format', () async {
    final prefs = await prefsWith({
      'trip_history': jsonEncode([
        {
          'id': 'legacy',
          'destinationName': 'Old',
          'latitude': 1,
          'longitude': 2,
          'startedAt': '2026-01-02T03:04:05.000Z',
        },
      ]),
    });

    final restored = SharedPreferencesTripRepository(prefs).loadHistory();
    expect(restored.single.id, 'legacy');
  });
}

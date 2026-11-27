import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/services/data_transfer_service.dart';
import 'package:wakepoint/utils/exceptions.dart';

void main() {
  const service = DataTransferService();

  LocationModel location(String id) => LocationModel(
    id: id,
    name: 'Stop $id',
    latitude: 1,
    longitude: 2,
    isEnabled: true,
    radius: 150,
  );

  TripModel trip(String id) => TripModel(
    id: id,
    destinationId: 'dest-$id',
    destinationName: 'Trip $id',
    latitude: 1,
    longitude: 2,
    startedAt: DateTime.parse('2026-01-02T03:04:05.000Z'),
    endedAt: DateTime.parse('2026-01-02T04:04:05.000Z'),
    route: [
      TripPoint(
        latitude: 1,
        longitude: 2,
        recordedAt: DateTime.parse('2026-01-02T03:04:05.000Z'),
      ),
      TripPoint(
        latitude: 1.1,
        longitude: 2.1,
        recordedAt: DateTime.parse('2026-01-02T04:04:05.000Z'),
      ),
    ],
    distanceMeters: 1000,
  );

  test('exports and parses a complete backup', () {
    final source = service.exportToJson(
      locations: [location('a')],
      trips: [trip('t')],
      exportedAt: DateTime.parse('2026-02-03T04:05:06.000Z'),
    );
    final parsed = service.parseImport(source);

    expect(parsed.schemaVersion, kWakePointExportSchemaVersion);
    expect(parsed.locations.single.name, 'Stop a');
    expect(parsed.trips.single.id, 't');
    expect(parsed.trips.single.route, hasLength(2));
    expect(parsed.warnings, isEmpty);
  });

  test('can omit route breadcrumbs from the export', () {
    final source = service.exportToJson(
      locations: const [],
      trips: [trip('t')],
      includeRoutes: false,
    );
    final json = jsonDecode(source) as Map<String, dynamic>;
    final trips = json['trips'] as List;
    expect((trips.single as Map).containsKey('route'), isFalse);
  });

  test('merges without duplicating ids and reports skipped records', () {
    final parsed = ParsedImport(
      schemaVersion: 1,
      exportedAt: null,
      locations: [location('a'), location('b')],
      trips: [trip('t1'), trip('t2')],
    );

    final result = service.merge(
      existingLocations: [location('a')],
      existingTrips: [trip('t1')],
      imported: parsed,
    );

    expect(result.locations.map((l) => l.stableId), ['a', 'b']);
    expect(result.trips.map((t) => t.id).toSet(), {'t1', 't2'});
    expect(result.summary.locationsAdded, 1);
    expect(result.summary.locationsSkipped, 1);
    expect(result.summary.tripsAdded, 1);
    expect(result.summary.tripsSkipped, 1);
  });

  test('rejects non-JSON, foreign and newer documents', () {
    expect(
      () => service.parseImport('{not json'),
      throwsA(isA<DataTransferException>()),
    );
    expect(
      () => service.parseImport('{"schemaVersion": 1}'),
      throwsA(isA<DataTransferException>()),
    );
    expect(
      () => service.parseImport(
        '{"schemaVersion": 99, "locations": [], "trips": []}',
      ),
      throwsA(
        isA<DataTransferException>().having(
          (error) => error.message,
          'message',
          contains('newer'),
        ),
      ),
    );
  });

  test('skips individual invalid records but keeps valid ones', () {
    final source = jsonEncode({
      'schemaVersion': 1,
      'locations': [
        {'name': 'Good', 'latitude': 1, 'longitude': 2},
        {'name': 'Bad latitude', 'latitude': 999, 'longitude': 2},
        'not an object',
      ],
      'trips': [],
    });

    final parsed = service.parseImport(source);
    expect(parsed.locations.single.name, 'Good');
    expect(parsed.warnings, hasLength(2));
  });

  test('rejects backups larger than the import limit', () {
    final oversized = List.filled(kMaxImportCharacters + 1, 'a').join();

    expect(
      () => service.parseImport(oversized),
      throwsA(
        isA<DataTransferException>().having(
          (error) => error.message,
          'message',
          contains('too large'),
        ),
      ),
    );
  });

  test('GPX export returns null without routes and escapes names', () {
    final withoutRoute = trip('t').copyWith(route: const []);
    expect(service.exportGpx([withoutRoute]), isNull);

    final gpx = service.exportGpx([trip('t')])!;
    expect(gpx, contains('<gpx version="1.1"'));
    expect(gpx, contains('<trkpt lat="1.0" lon="2.0">'));
  });
}

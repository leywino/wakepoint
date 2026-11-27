import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/models/transport_mode.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/utils/id_generator.dart';

void main() {
  group('TransportMode', () {
    test('maps unknown and missing storage values to the legacy default', () {
      expect(TransportModeX.fromStorage(null), TransportMode.bus);
      expect(TransportModeX.fromStorage('teleport'), TransportMode.bus);
      expect(
        TransportModeX.fromStorage('walking', fallback: TransportMode.car),
        TransportMode.walking,
      );
      expect(
        TransportModeX.fromStorage('nonsense', fallback: TransportMode.car),
        TransportMode.car,
      );
    });

    test('every mode has a label and a positive suggested radius', () {
      for (final mode in TransportMode.values) {
        expect(mode.label, isNotEmpty);
        expect(mode.suggestedRadiusMeters, greaterThan(0));
      }
    });
  });

  group('Id generation', () {
    test('generates RFC 4122 version 4 identifiers', () {
      final id = generateId();
      expect(id, hasLength(36));
      expect(id[14], '4');
      expect('89ab', contains(id[19].toLowerCase()));
      expect(generateId(), isNot(generateId()));
    });

    test('legacy ids are deterministic but distinct per destination', () {
      final createdAt = DateTime(2026, 1, 2, 3, 4, 5);
      final a = legacyIdFor(createdAt, 'Home', 1, 2);
      final b = legacyIdFor(createdAt, 'Home', 1, 2);
      final c = legacyIdFor(createdAt, 'Work', 1, 2);
      expect(a, b);
      expect(a, isNot(c));
      expect(a, isNotEmpty);
    });
  });

  group('TripModel', () {
    TripModel trip() => TripModel(
      id: 'trip-1',
      destinationId: 'dest-1',
      destinationName: 'Station',
      latitude: 1,
      longitude: 2,
      startedAt: DateTime.parse('2026-01-02T03:04:05.000Z'),
      endedAt: DateTime.parse('2026-01-02T03:34:05.000Z'),
      status: TripStatus.alarmTriggered,
      alarmTriggered: true,
      transportMode: TransportMode.train,
      arrivalRadiusMeters: 200,
      distanceMeters: 4321,
      route: [
        TripPoint(
          latitude: 1,
          longitude: 2,
          recordedAt: DateTime.parse('2026-01-02T03:04:05.000Z'),
          accuracyMeters: 8,
        ),
        TripPoint(
          latitude: 1.1,
          longitude: 2.1,
          recordedAt: DateTime.parse('2026-01-02T03:34:05.000Z'),
        ),
      ],
    );

    test('round-trips all trip fields', () {
      final original = trip();
      final restored = TripModel.fromJson(original.toJson());
      expect(restored, original);
      expect(restored.duration, const Duration(minutes: 30));
    });

    test('legacy records without new fields migrate safely', () {
      final restored = TripModel.fromJson({
        'id': 'legacy',
        'destinationName': 'Old stop',
        'latitude': 1,
        'longitude': 2,
        'startedAt': '2026-01-02T03:04:05.000Z',
        'alarmTriggered': true,
      });

      expect(restored.status, TripStatus.alarmTriggered);
      expect(restored.transportMode, TransportMode.bus);
      expect(restored.arrivalRadiusMeters, 150);
      expect(restored.route, isEmpty);
      expect(restored.distanceMeters, isNull);
    });

    test('invalid required fields throw instead of producing junk', () {
      expect(
        () => TripModel.fromJson({'id': 'x'}),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => TripModel.fromJson({
          'id': 'x',
          'destinationName': 'Y',
          'latitude': 1,
          'longitude': 2,
          'startedAt': 'not-a-date',
        }),
        throwsA(isA<FormatException>()),
      );
    });

    test('hasRoute requires more than one point', () {
      final single = trip().copyWith(route: [trip().route.first]);
      expect(single.hasRoute, isFalse);
      expect(trip().hasRoute, isTrue);
    });
  });
}

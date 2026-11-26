import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/models/location_model.dart';

void main() {
  group('LocationModel', () {
    test('serializes and deserializes every field', () {
      final model = LocationModel(
        name: 'Gym',
        latitude: 12.34,
        longitude: 56.78,
        isEnabled: false,
        radius: 250,
        createdAt: DateTime.parse('2026-02-03T04:05:06.000Z'),
      );

      final restored = LocationModel.fromJson(model.toJson());

      expect(restored.name, model.name);
      expect(restored.latitude, model.latitude);
      expect(restored.longitude, model.longitude);
      expect(restored.isEnabled, isFalse);
      expect(restored.radius, model.radius);
      expect(restored.createdAt, model.createdAt);
    });

    test('defaults radius when missing and tolerates a bad createdAt', () {
      final restored = LocationModel.fromJson({
        'name': 'Park',
        'latitude': 1,
        'longitude': 2,
        'isEnabled': true,
        'createdAt': 'not-a-date',
      });

      expect(restored.radius, 150.0);
      expect(restored.createdAt, isNull);
    });

    test('copyWith changes only the requested fields', () {
      final original = LocationModel(
        name: 'Home',
        latitude: 1,
        longitude: 2,
        isEnabled: true,
        radius: 100,
        createdAt: DateTime(2026, 1, 1),
      );

      final renamed = original.copyWith(name: 'House');

      expect(renamed.name, 'House');
      expect(renamed.latitude, original.latitude);
      expect(renamed.createdAt, original.createdAt);
      expect(original.name, 'Home');
    });

    test('copyWith keeps the original createdAt when not provided', () {
      final createdAt = DateTime(2026, 1, 1);
      final original = LocationModel(
        name: 'Home',
        latitude: 1,
        longitude: 2,
        isEnabled: true,
        radius: 100,
        createdAt: createdAt,
      );

      expect(original.copyWith(radius: 500).createdAt, createdAt);
    });
  });
}

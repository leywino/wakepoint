import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';
import 'package:wakepoint/providers/location/location_repository.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeLocationRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeLocationRepository();
    container = ProviderContainer(
      overrides: [locationRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
  });

  test('build loads saved locations', () {
    repository.locations = [testLocation(name: 'Home')];

    expect(
      container.read(locationNotifierProvider).locations.single.name,
      'Home',
    );
  });

  test('addLocation appends and persists', () async {
    final notifier = container.read(locationNotifierProvider.notifier);

    await notifier.addLocation(testLocation(name: 'Office'));

    expect(
      container.read(locationNotifierProvider).locations.single.name,
      'Office',
    );
    expect(repository.locations.single.name, 'Office');
    expect(repository.saveCount, 1);
  });

  test('addLocation assigns a createdAt when missing', () async {
    final notifier = container.read(locationNotifierProvider.notifier);
    final location = LocationModel(
      name: 'New',
      latitude: 1,
      longitude: 2,
      isEnabled: true,
      radius: 150,
    );

    await notifier.addLocation(location);

    expect(
      container.read(locationNotifierProvider).locations.single.createdAt,
      isNotNull,
    );
  });

  test(
    'editLocation replaces by original createdAt and preserves it',
    () async {
      final createdAt = DateTime(2025, 5, 5);
      repository.locations = [testLocation(name: 'Old', createdAt: createdAt)];
      final notifier = container.read(locationNotifierProvider.notifier);

      final updated = testLocation(
        name: 'Renamed',
        latitude: 10,
        longitude: 20,
        createdAt: DateTime(2025, 6, 6),
      );
      final result = await notifier.editLocation(createdAt, updated);

      final saved = container.read(locationNotifierProvider).locations.single;
      expect(result, isTrue);
      expect(saved.name, 'Renamed');
      expect(saved.latitude, 10);
      expect(saved.createdAt, createdAt);
    },
  );

  test('editLocation returns false for an unknown createdAt', () async {
    final notifier = container.read(locationNotifierProvider.notifier);

    final result = await notifier.editLocation(DateTime(2020), testLocation());

    expect(result, isFalse);
    expect(container.read(locationNotifierProvider).locations, isEmpty);
  });

  test('renameLocation renames without changing identity', () async {
    final createdAt = DateTime(2025, 5, 5);
    repository.locations = [testLocation(name: 'Old', createdAt: createdAt)];
    final notifier = container.read(locationNotifierProvider.notifier);

    await notifier.renameLocation(
      container.read(locationNotifierProvider).locations.single,
      'New name',
    );

    final saved = container.read(locationNotifierProvider).locations.single;
    expect(saved.name, 'New name');
    expect(saved.createdAt, createdAt);
  });

  test('removeLocation removes and shifts the selected index', () async {
    repository.locations = [
      testLocation(name: 'A', createdAt: DateTime(2025, 1, 1)),
      testLocation(name: 'B', createdAt: DateTime(2025, 1, 2)),
      testLocation(name: 'C', createdAt: DateTime(2025, 1, 3)),
    ];
    final notifier = container.read(locationNotifierProvider.notifier);
    notifier.setSelectedLocation(2);

    await notifier.removeLocation(1);

    final state = container.read(locationNotifierProvider);
    expect(state.locations.map((l) => l.name), ['A', 'C']);
    expect(state.selectedIndex, 1);
    expect(repository.locations.length, 2);
  });

  test('removing the selected location clears the selection', () async {
    repository.locations = [testLocation(name: 'A'), testLocation(name: 'B')];
    final notifier = container.read(locationNotifierProvider.notifier);
    notifier.setSelectedLocation(0);

    await notifier.removeLocation(0);

    expect(container.read(locationNotifierProvider).selectedIndex, isNull);
  });

  test(
    'editLocationByStableId updates a legacy record without createdAt',
    () async {
      final legacy = LocationModel(
        name: 'Legacy',
        latitude: 1,
        longitude: 2,
        isEnabled: true,
        radius: 150,
      );
      repository.locations = [legacy];
      final notifier = container.read(locationNotifierProvider.notifier);

      final result = await notifier.editLocationByStableId(
        legacy.stableId,
        legacy.copyWith(name: 'Legacy renamed', latitude: 9, longitude: 8),
      );

      final saved = container.read(locationNotifierProvider).locations.single;
      expect(result, isTrue);
      expect(saved.name, 'Legacy renamed');
      expect(saved.createdAt, isNull);
      expect(saved.stableId, legacy.stableId);
    },
  );

  test(
    'editLocationByStableId targets the right duplicate timestamp',
    () async {
      final createdAt = DateTime(2025, 5, 5);
      final first = testLocation(name: 'First', createdAt: createdAt);
      final second = testLocation(
        name: 'Second',
        latitude: 10,
        longitude: 11,
        createdAt: createdAt,
      );
      repository.locations = [first, second];
      final notifier = container.read(locationNotifierProvider.notifier);

      await notifier.editLocationByStableId(
        second.stableId,
        second.copyWith(name: 'Second renamed'),
      );

      final locations = container.read(locationNotifierProvider).locations;
      expect(locations.map((l) => l.name), ['First', 'Second renamed']);
    },
  );

  test('removeByStableId removes only the matching record', () async {
    final first = testLocation(name: 'A', createdAt: DateTime(2025, 1, 1));
    final second = testLocation(name: 'B', createdAt: DateTime(2025, 1, 2));
    repository.locations = [first, second];
    final notifier = container.read(locationNotifierProvider.notifier);
    notifier.setSelectedLocation(1);

    await notifier.removeByStableId(second.stableId);

    final state = container.read(locationNotifierProvider);
    expect(state.locations.map((l) => l.name), ['A']);
    expect(state.selectedIndex, isNull);
    expect(repository.locations.map((l) => l.name), ['A']);
  });

  test('setSelectedLocation ignores out-of-range indexes', () async {
    final notifier = container.read(locationNotifierProvider.notifier);
    await notifier.addLocation(testLocation());

    notifier.setSelectedLocation(1);

    expect(container.read(locationNotifierProvider).selectedIndex, isNull);
  });
}

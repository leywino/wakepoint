import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';
import 'package:wakepoint/providers/trip/trip_repository.dart';

import '../../helpers/fakes.dart';

TripModel tripFixture({required String id}) {
  return TripModel(
    id: id,
    destinationName: 'Destination $id',
    latitude: 1,
    longitude: 2,
    startedAt: DateTime(2026, 1, 1),
  );
}

void main() {
  late FakeTripRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeTripRepository();
    container = ProviderContainer(
      overrides: [tripRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
  });

  test('build loads persisted history', () {
    repository.history = [tripFixture(id: 'old')];

    expect(container.read(tripNotifierProvider).history.single.id, 'old');
  });

  test('startTrip exposes an active trip', () {
    final notifier = container.read(tripNotifierProvider.notifier);

    final trip = notifier.startTrip(testLocation(name: 'Home'));

    expect(container.read(tripNotifierProvider).activeTrip?.id, trip.id);
    expect(
      container.read(tripNotifierProvider).activeTrip?.destinationName,
      'Home',
    );
  });

  test('completeActiveTrip adds to history and persists', () async {
    final notifier = container.read(tripNotifierProvider.notifier);
    notifier.startTrip(testLocation(name: 'Office'));

    await notifier.markAlarmTriggered();
    await notifier.completeActiveTrip(alarmTriggered: true);

    final state = container.read(tripNotifierProvider);
    expect(state.activeTrip, isNull);
    expect(state.history.single.destinationName, 'Office');
    expect(state.history.single.alarmTriggered, isTrue);
    expect(state.history.single.endedAt, isNotNull);
    expect(repository.history.single.destinationName, 'Office');
  });

  test('addTrip prepends and caps history', () async {
    final notifier = container.read(tripNotifierProvider.notifier);
    for (var i = 0; i < kMaxTripHistory; i++) {
      await notifier.addTrip(tripFixture(id: '$i'));
    }

    await notifier.addTrip(tripFixture(id: 'new'));

    final history = container.read(tripNotifierProvider).history;
    expect(history.length, kMaxTripHistory);
    expect(history.first.id, 'new');
  });

  test('removeTripAt removes the requested entry', () async {
    final notifier = container.read(tripNotifierProvider.notifier);
    await notifier.addTrip(tripFixture(id: 'a'));
    await notifier.addTrip(tripFixture(id: 'b'));

    await notifier.removeTripAt(0);

    expect(container.read(tripNotifierProvider).history.single.id, 'a');
  });

  test('route breadcrumbs are capped to the most recent points', () async {
    final notifier = container.read(tripNotifierProvider.notifier);
    notifier.startTrip(testLocation(name: 'Office'));

    final route = List.generate(
      kMaxRoutePointsPerTrip + 5,
      (index) => TripPoint(
        latitude: 1,
        longitude: 2,
        recordedAt: DateTime(2026, 1, 1).add(Duration(seconds: index)),
      ),
    );

    await notifier.updateActiveRoute(route: route, distanceMeters: 100);

    final stored = container.read(tripNotifierProvider).activeTrip!.route;
    expect(stored, hasLength(kMaxRoutePointsPerTrip));
    expect(stored.first.recordedAt, route[5].recordedAt);

    await notifier.completeActiveTrip(route: route);

    final historyRoute = container
        .read(tripNotifierProvider)
        .history
        .single
        .route;
    expect(historyRoute, hasLength(kMaxRoutePointsPerTrip));
  });

  test('clearHistory empties history', () async {
    final notifier = container.read(tripNotifierProvider.notifier);
    await notifier.addTrip(tripFixture(id: 'a'));

    await notifier.clearHistory();

    expect(container.read(tripNotifierProvider).history, isEmpty);
    expect(repository.history, isEmpty);
  });
}

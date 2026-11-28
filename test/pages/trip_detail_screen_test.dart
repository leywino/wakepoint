import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/design/app_theme.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/pages/trip_detail_screen.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';

import '../helpers/fakes.dart';
import '../helpers/widget_harness.dart';

TripModel trip({
  String id = 'trip-1',
  TripStatus status = TripStatus.alarmTriggered,
  bool alarmTriggered = true,
  DateTime? endedAt,
  double? distanceMeters = 4200,
  List<TripPoint> route = const [],
}) => TripModel(
  id: id,
  destinationId: 'dest-1',
  destinationName: 'Central Station',
  latitude: 52.52,
  longitude: 13.4,
  startedAt: DateTime(2026, 1, 2, 8, 30),
  endedAt: endedAt ?? DateTime(2026, 1, 2, 10),
  status: status,
  alarmTriggered: alarmTriggered,
  distanceMeters: distanceMeters,
  route: route,
);

void main() {
  /// A tall viewport builds the whole detail list, so assertions do not depend
  /// on manual scrolling.
  Future<void> pumpTrip(
    WidgetTester tester, {
    required FakeTripRepository trips,
    FakeSettingsRepository? settings,
  }) async {
    tester.view.physicalSize = const Size(1000, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = createTestContainer(
      tripRepository: trips,
      settingsRepository: settings,
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: WakeTheme.light(),
          home: const TripDetailScreen(tripId: 'trip-1'),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows an empty state for an unknown trip', (tester) async {
    await tester.pumpWidget(
      wrapScreen(
        const TripDetailScreen(tripId: 'missing'),
        tripRepository: FakeTripRepository(),
      ),
    );
    await tester.pump();

    expect(find.text('Trip not found'), findsOneWidget);
  });

  testWidgets('renders an alarm-triggered trip with its stats', (tester) async {
    await pumpTrip(tester, trips: FakeTripRepository([trip()]));

    expect(find.text('Central Station'), findsWidgets);
    expect(find.text('You were woken on arrival'), findsOneWidget);
    expect(find.text('1h 30m'), findsWidgets);
    expect(find.text('4.2 km'), findsOneWidget);
    expect(find.text('Triggered at the destination'), findsOneWidget);
    expect(
      find.textContaining('Route breadcrumbs were not recorded'),
      findsOneWidget,
    );
  });

  testWidgets('renders a cancelled trip honestly', (tester) async {
    await pumpTrip(
      tester,
      trips: FakeTripRepository([
        trip(status: TripStatus.cancelled, alarmTriggered: false),
      ]),
    );

    expect(find.text('Trip cancelled'), findsWidgets);
    expect(find.text('Not triggered during this trip'), findsOneWidget);
  });

  testWidgets('renders a completed trip without a recorded distance', (
    tester,
  ) async {
    await pumpTrip(
      tester,
      trips: FakeTripRepository([
        trip(
          status: TripStatus.completed,
          alarmTriggered: false,
          distanceMeters: null,
        ),
      ]),
    );

    expect(find.text('Trip completed'), findsOneWidget);
    expect(find.text('Not recorded'), findsOneWidget);
  });

  testWidgets('summarises a recorded route', (tester) async {
    final points = [
      TripPoint(
        latitude: 52.52,
        longitude: 13.4,
        recordedAt: DateTime(2026, 1, 2, 8, 31),
      ),
      TripPoint(
        latitude: 52.53,
        longitude: 13.41,
        recordedAt: DateTime(2026, 1, 2, 8, 41),
      ),
      TripPoint(
        latitude: 52.54,
        longitude: 13.42,
        recordedAt: DateTime(2026, 1, 2, 8, 51),
      ),
    ];
    await pumpTrip(tester, trips: FakeTripRepository([trip(route: points)]));

    expect(find.text('Route recorded with 3 points.'), findsOneWidget);
    expect(find.text('3 route points'), findsOneWidget);
  });

  testWidgets('uses the preferred unit system', (tester) async {
    await pumpTrip(
      tester,
      trips: FakeTripRepository([trip()]),
      settings: FakeSettingsRepository(
        const SettingsState(preferredUnitSystem: UnitSystem.imperial),
      ),
    );

    expect(find.text('2.6 mi'), findsOneWidget);
  });

  testWidgets('renders an in-progress trip', (tester) async {
    await pumpTrip(
      tester,
      trips: FakeTripRepository([
        TripModel(
          id: 'trip-1',
          destinationName: 'Central Station',
          latitude: 52.52,
          longitude: 13.4,
          startedAt: DateTime(2026, 1, 2, 8, 30),
        ),
      ]),
    );

    expect(find.text('Still in progress'), findsWidgets);
    expect(find.text('In progress'), findsWidgets);
  });
}

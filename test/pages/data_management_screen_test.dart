import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/pages/data_management_screen.dart';

import '../helpers/fakes.dart';
import '../helpers/widget_harness.dart';

void main() {
  TripModel trip({required bool withRoute}) => TripModel(
    id: 'trip-1',
    destinationId: 'dest-1',
    destinationName: 'Office',
    latitude: 1,
    longitude: 2,
    startedAt: DateTime(2026, 1, 2, 8),
    endedAt: DateTime(2026, 1, 2, 9),
    route: withRoute
        ? [
            TripPoint(
              latitude: 1,
              longitude: 2,
              recordedAt: DateTime(2026, 1, 2, 8),
            ),
            TripPoint(
              latitude: 1.1,
              longitude: 2.1,
              recordedAt: DateTime(2026, 1, 2, 9),
            ),
          ]
        : const [],
  );

  testWidgets('enables GPX export only when routes exist', (tester) async {
    await tester.pumpWidget(
      wrapScreen(
        const DataManagementScreen(),
        tripRepository: FakeTripRepository([trip(withRoute: false)]),
      ),
    );
    await tester.pump();

    expect(find.text('No routes to export'), findsOneWidget);

    await tester.pumpWidget(
      wrapScreen(
        const DataManagementScreen(),
        tripRepository: FakeTripRepository([trip(withRoute: true)]),
      ),
    );
    await tester.pump();

    expect(find.text('Export GPX (recorded routes)'), findsOneWidget);
  });

  testWidgets('explains that active trips must stop before import', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapScreen(
        const DataManagementScreen(),
        locationRepository: FakeLocationRepository(
          locations: [testLocation()],
          activeTripId: testLocation().stableId,
        ),
        tripRepository: FakeTripRepository(
          const [],
          TripModel(
            id: 'active',
            destinationId: testLocation().stableId,
            destinationName: 'Office',
            latitude: 1,
            longitude: 2,
            startedAt: DateTime(2026, 1, 2, 8),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.scrollUntilVisible(
      find.textContaining('Stop the active trip before importing'),
      200,
    );

    expect(
      find.textContaining('Stop the active trip before importing'),
      findsOneWidget,
    );
  });
}

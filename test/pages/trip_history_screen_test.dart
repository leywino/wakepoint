import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/pages/trip_history_screen.dart';

import '../helpers/fakes.dart';
import '../helpers/widget_harness.dart';

void main() {
  TripModel trip() => TripModel(
    id: 'trip-1',
    destinationId: 'dest-1',
    destinationName: 'Central Station',
    latitude: 52.52,
    longitude: 13.4,
    startedAt: DateTime(2026, 1, 2, 8, 30),
    endedAt: DateTime(2026, 1, 2, 9),
    status: TripStatus.alarmTriggered,
    alarmTriggered: true,
    distanceMeters: 4200,
  );

  testWidgets('renders history and filters by search text', (tester) async {
    await tester.pumpWidget(
      wrapScreen(
        const TripHistoryScreen(),
        tripRepository: FakeTripRepository([trip()]),
      ),
    );
    await tester.pump();

    expect(find.text('Trip history'), findsOneWidget);
    expect(find.text('Central Station'), findsOneWidget);
    expect(find.textContaining('Alarm'), findsWidgets);

    await tester.enterText(find.byType(TextField), 'missing stop');
    await tester.pump();

    expect(find.text('No matching trips'), findsOneWidget);
    expect(find.text('Central Station'), findsNothing);
  });

  testWidgets('shows an empty state when no trips were recorded', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapScreen(
        const TripHistoryScreen(),
        tripRepository: FakeTripRepository(),
      ),
    );
    await tester.pump();

    expect(find.text('No trips yet'), findsOneWidget);
  });
}

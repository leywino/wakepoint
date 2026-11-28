import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/pages/data_management_screen.dart';
import 'package:wakepoint/services/data_transfer_service.dart';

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

  String backupJson({
    int schemaVersion = 1,
    List<Map<String, dynamic>>? locations,
    List<Map<String, dynamic>>? trips,
  }) => jsonEncode({
    'app': 'wakepoint',
    'schemaVersion': schemaVersion,
    'exportedAt': DateTime(2026, 1, 3).toUtc().toIso8601String(),
    'locations': locations ?? [testLocation(name: 'Home').toJson()],
    'trips': trips ?? [trip(withRoute: false).toJson()],
  });

  Future<void> pumpDataScreen(
    WidgetTester tester, {
    required Future<Uint8List?> Function() reader,
    FakeLocationRepository? locationRepository,
    FakeTripRepository? tripRepository,
  }) async {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      wrapScreen(
        DataManagementScreen(readBackupFile: reader),
        locationRepository: locationRepository,
        tripRepository: tripRepository,
      ),
    );
    await tester.pump();
  }

  testWidgets('merges an imported backup', (tester) async {
    final trips = FakeTripRepository();
    final locations = FakeLocationRepository();
    await pumpDataScreen(
      tester,
      reader: () async => Uint8List.fromList(utf8.encode(backupJson())),
      locationRepository: locations,
      tripRepository: trips,
    );

    await tester.tap(find.text('Import backup'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Merge'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(locations.locations, hasLength(1));
    expect(trips.history, hasLength(1));
    expect(
      find.textContaining('Added 1 destination(s) and 1 trip(s)'),
      findsOneWidget,
    );
  });

  testWidgets('reports duplicates instead of adding them twice', (
    tester,
  ) async {
    final existing = testLocation(name: 'Home');
    final locations = FakeLocationRepository(locations: [existing]);
    await pumpDataScreen(
      tester,
      reader: () async => Uint8List.fromList(
        utf8.encode(
          backupJson(locations: [existing.toJson()], trips: const []),
        ),
      ),
      locationRepository: locations,
    );

    await tester.tap(find.text('Import backup'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Merge'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(locations.locations, hasLength(1));
    expect(find.textContaining('skipped 1 duplicate(s)'), findsOneWidget);
  });

  testWidgets('replaces existing data only when asked', (tester) async {
    final locations = FakeLocationRepository(
      locations: [testLocation(name: 'Old stop')],
    );
    final trips = FakeTripRepository([trip(withRoute: false)]);
    await pumpDataScreen(
      tester,
      reader: () async =>
          Uint8List.fromList(utf8.encode(backupJson(trips: const []))),
      locationRepository: locations,
      tripRepository: trips,
    );

    await tester.tap(find.text('Import backup'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Replace'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(locations.locations.single.name, 'Home');
    expect(trips.history, isEmpty);
    expect(
      find.textContaining('Replaced data with 1 destination(s)'),
      findsOneWidget,
    );
  });

  testWidgets('rejects invalid JSON before writing anything', (tester) async {
    final locations = FakeLocationRepository();
    await pumpDataScreen(
      tester,
      reader: () async => Uint8List.fromList(utf8.encode('{not json')),
      locationRepository: locations,
    );

    await tester.tap(find.text('Import backup'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('This file is not valid JSON.'), findsOneWidget);
    expect(locations.locations, isEmpty);
  });

  testWidgets('rejects a backup from a newer schema', (tester) async {
    await pumpDataScreen(
      tester,
      reader: () async =>
          Uint8List.fromList(utf8.encode(backupJson(schemaVersion: 99))),
    );

    await tester.tap(find.text('Import backup'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text('This backup was created by a newer WakePoint version.'),
      findsOneWidget,
    );
  });

  testWidgets('rejects an oversized file before decoding it', (tester) async {
    await pumpDataScreen(
      tester,
      reader: () async => Uint8List(kMaxImportBytes + 1),
    );

    await tester.tap(find.text('Import backup'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Import failed'), findsOneWidget);
    expect(find.textContaining('larger than 20 MB'), findsOneWidget);
  });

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

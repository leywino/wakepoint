import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakepoint/design/app_theme.dart';
import 'package:wakepoint/models/geofence.dart';
import 'package:wakepoint/pages/diagnostics_screen.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';
import 'package:wakepoint/providers/location/tracking_notifier.dart';
import 'package:wakepoint/services/storage_schema.dart';
import 'package:wakepoint/utils/logger.dart';

import '../helpers/fakes.dart';
import '../helpers/widget_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(mockToastChannel);
  tearDown(clearToastChannel);

  Future<void> pumpDiagnostics(
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    // A tall viewport builds the whole list so assertions do not depend on
    // scroll position.
    tester.view.physicalSize = const Size(1200, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: WakeTheme.light(),
          home: const DiagnosticsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('renders the native registration state', (tester) async {
    final geofence = FakeGeofenceRepository()
      ..statusValue = GeofenceStatus(
        registered: true,
        destinationName: 'Office',
        tripId: 'dest-1',
        monitoredRegions: 1,
        arrivalRadiusMeters: 150,
        authorizationStatus: 'always',
        fullScreenIntentAllowed: true,
        notificationsEnabled: true,
        exactAlarmsAllowed: true,
        lastEventAt: DateTime.utc(2026, 1, 1, 12),
      );
    final container = createTestContainer(geofenceRepository: geofence);
    addTearDown(container.dispose);

    await pumpDiagnostics(tester, container);

    expect(find.text('Registration (native)'), findsOneWidget);
    expect(find.text('Office'), findsOneWidget);
    expect(find.text('allowed'), findsWidgets);
    expect(find.text('2026-01-01T12:00:00.000Z'), findsOneWidget);
  });

  testWidgets('flags a mismatch between the trip and the registration', (
    tester,
  ) async {
    final locations = FakeLocationRepository(
      locations: [testLocation(name: 'Office')],
    );
    final geofence = FakeGeofenceRepository()
      ..statusValue = const GeofenceStatus(
        registered: true,
        destinationName: 'Office',
        tripId: 'stale-trip',
      );
    final container = createTestContainer(
      locationRepository: locations,
      geofenceRepository: geofence,
    );
    addTearDown(container.dispose);

    container.read(locationNotifierProvider.notifier).setSelectedLocation(0);
    await container.read(trackingNotifierProvider.notifier).toggleTracking();

    await pumpDiagnostics(tester, container);

    expect(find.text('NO — stop and restart the trip'), findsOneWidget);
  });

  testWidgets('reports the persisted storage schema', (tester) async {
    SharedPreferences.setMockInitialValues({
      kStorageSchemaVersionKey: kAppStorageSchemaVersion,
    });
    final prefs = await SharedPreferences.getInstance();
    final container = createTestContainer(prefs: prefs);
    addTearDown(container.dispose);

    await pumpDiagnostics(tester, container);

    expect(find.text('Schema version'), findsOneWidget);
    expect(find.text('$kAppStorageSchemaVersion'), findsWidgets);
    expect(find.text('clean'), findsOneWidget);
  });

  testWidgets('refuses to test the alarm while a trip is active', (
    tester,
  ) async {
    final locations = FakeLocationRepository(
      locations: [testLocation(name: 'Office')],
    );
    final geofence = FakeGeofenceRepository()
      ..statusValue = const GeofenceStatus(registered: true);
    final container = createTestContainer(
      locationRepository: locations,
      geofenceRepository: geofence,
    );
    addTearDown(container.dispose);

    container.read(locationNotifierProvider.notifier).setSelectedLocation(0);
    await container.read(trackingNotifierProvider.notifier).toggleTracking();

    await pumpDiagnostics(tester, container);
    await tester.tap(find.text('Test arrival alert'));
    await tester.pump();
    // Let the blocking toast timer expire before the test ends.
    await tester.pump(const Duration(seconds: 2));

    expect(
      container.read(trackingNotifierProvider).isTracking,
      isTrue,
      reason: 'the diagnostics test must not silently change trip state',
    );
  });

  testWidgets('clears the diagnostic log', (tester) async {
    final container = createTestContainer();
    addTearDown(container.dispose);
    log('entry to clear', tag: 'Startup');

    await pumpDiagnostics(tester, container);
    // The screen reads the in-memory log; clear it through the UI.
    await tester.tap(find.text('Clear diagnostics logs'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    expect(recentLogs, isEmpty);
  });
}

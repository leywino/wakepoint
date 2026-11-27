import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/design/app_theme.dart';
import 'package:wakepoint/pages/home_screen.dart';
import 'package:wakepoint/utils/exceptions.dart';

import '../helpers/fakes.dart';
import '../helpers/widget_harness.dart';

void main() {
  late FakeLocationRepository locationRepository;
  late FakeGeofenceRepository geofenceRepository;
  late FakeNotificationService notificationService;
  late FakeLocationService locationService;

  setUp(() {
    mockToastChannel();
    locationRepository = FakeLocationRepository();
    geofenceRepository = FakeGeofenceRepository();
    notificationService = FakeNotificationService();
    locationService = FakeLocationService();
  });

  tearDown(clearToastChannel);

  Future<void> pumpHome(WidgetTester tester) async {
    await tester.pumpWidget(
      wrapScreen(
        const HomeScreen(),
        locationRepository: locationRepository,
        geofenceRepository: geofenceRepository,
        notificationService: notificationService,
        locationService: locationService,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // Let the "fetching location" toast timer expire so no timers remain
    // pending when the test finishes.
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('shows empty state when no destinations are saved', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(find.text(appName), findsOneWidget);
    expect(find.text('No destinations yet'), findsOneWidget);
  });

  testWidgets('renders saved destinations', (tester) async {
    locationRepository = FakeLocationRepository(
      locations: [
        testLocation(name: 'Office'),
        testLocation(name: 'Gym', createdAt: DateTime(2026, 1, 2)),
      ],
    );

    await pumpHome(tester);

    expect(find.text('Office'), findsOneWidget);
    expect(find.text('Gym'), findsOneWidget);
    expect(find.text('Your destinations'), findsOneWidget);
  });

  testWidgets('long press enters selection mode', (tester) async {
    locationRepository = FakeLocationRepository(
      locations: [testLocation(name: 'Office')],
    );

    await pumpHome(tester);

    await tester.longPress(find.text('Office'));
    await tester.pump();

    expect(find.text('1 selected'), findsOneWidget);
    expect(find.text('Choose destinations'), findsOneWidget);
    expect(find.byType(Checkbox), findsWidgets);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('selecting a destination exposes the start trip button', (
    tester,
  ) async {
    locationRepository = FakeLocationRepository(
      locations: [testLocation(name: 'Office')],
    );

    await pumpHome(tester);

    expect(find.text('Start trip'), findsNothing);

    await tester.tap(find.text('Office'));
    await tester.pump();

    expect(find.text('Start trip'), findsOneWidget);
  });

  testWidgets('offers a retry when the initial location fix fails', (
    tester,
  ) async {
    locationService = FakeLocationService(
      positionError: const LocationUnavailableException('no gps'),
    );

    await pumpHome(tester);

    expect(
      find.textContaining('We could not get your location'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byTooltip('Retry location'), findsOneWidget);

    locationService.positionError = null;
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Expire the retry toast timer before the test ends.
    await tester.pump(const Duration(seconds: 2));

    expect(find.textContaining('We could not get your location'), findsNothing);
    expect(find.byTooltip('Add destination'), findsOneWidget);
  });

  testWidgets('renders saved destinations at large text scale', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    locationRepository = FakeLocationRepository(
      locations: [testLocation(name: 'Office')],
    );

    await pumpHome(tester);

    expect(tester.takeException(), isNull);
  });

  testWidgets('renders with the dark theme', (tester) async {
    locationRepository = FakeLocationRepository(
      locations: [testLocation(name: 'Office')],
    );
    final container = createTestContainer(
      locationRepository: locationRepository,
      geofenceRepository: geofenceRepository,
      notificationService: notificationService,
      locationService: locationService,
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: WakeTheme.dark(), home: const HomeScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Office'), findsOneWidget);
    expect(find.text('Your destinations'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('starting and stopping a trip updates the overview', (
    tester,
  ) async {
    locationRepository = FakeLocationRepository(
      locations: [testLocation(name: 'Office')],
    );

    await pumpHome(tester);
    await tester.tap(find.text('Office'));
    await tester.pump();

    await tester.tap(find.text('Start trip'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Tracking your trip'), findsOneWidget);
    expect(find.text('Stop trip'), findsOneWidget);
    expect(geofenceRepository.registerCount, 1);

    await tester.tap(find.text('Stop trip'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Start trip'), findsOneWidget);
    expect(geofenceRepository.removed, isTrue);
  });
}

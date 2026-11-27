import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/design/app_theme.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/pages/add_location_screen.dart';
import 'package:wakepoint/pages/alarm_screen.dart';
import 'package:wakepoint/pages/data_management_screen.dart';
import 'package:wakepoint/pages/diagnostics_screen.dart';
import 'package:wakepoint/pages/home_screen.dart';
import 'package:wakepoint/pages/onboarding_screen.dart';
import 'package:wakepoint/pages/permission_screen.dart';
import 'package:wakepoint/pages/settings_screen.dart';
import 'package:wakepoint/pages/trip_detail_screen.dart';
import 'package:wakepoint/pages/trip_history_screen.dart';
import 'package:wakepoint/providers/alarm/alarm_notifier.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';

import '../../test/helpers/fakes.dart';
import '../../test/helpers/widget_harness.dart';

/// Renders the main screens at phone size and writes PNGs to
/// `docs/screenshots/` for visual inspection. Google Maps is a platform view
/// and renders as a placeholder in a widget test; every other surface is real.
void main() {
  final boundaryKey = GlobalKey();
  final output = Directory('docs/screenshots');

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final loader = FontLoader('Poppins');
    for (final file in [
      'assets/fonts/Poppins-Regular.ttf',
      'assets/fonts/Poppins-Medium.ttf',
      'assets/fonts/Poppins-Bold.ttf',
    ]) {
      loader.addFont(rootBundle.load(file));
    }
    await loader.load();

    // Material icons live in the Flutter SDK cache rather than the app
    // bundle, so load them explicitly for faithful screenshots.
  });

  setUp(() {
    mockToastChannel();
    mockPermissionChannel();
  });

  tearDown(() {
    clearToastChannel();
    clearPermissionChannel();
  });

  Future<void> capture(WidgetTester tester, String name) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('${output.path}/$name.png')
        .writeAsBytes(data!.buffer.asUint8List());
  }

  Future<ProviderContainer> pumpScreen(
    WidgetTester tester,
    Widget screen, {
    bool dark = false,
    FakeLocationRepository? locationRepository,
    FakeTripRepository? tripRepository,
    FakeSettingsRepository? settingsRepository,
    FakePermissionsRepository? permissionsRepository,
    void Function(ProviderContainer container)? prepare,
  }) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = createTestContainer(
      locationRepository: locationRepository,
      tripRepository: tripRepository,
      settingsRepository: settingsRepository,
      permissionsRepository: permissionsRepository,
    );
    addTearDown(container.dispose);
    prepare?.call(container);

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: dark ? WakeTheme.dark() : WakeTheme.light(),
            home: screen,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    return container;
  }

  List<TripModel> sampleTrips() => [
    TripModel(
      id: 'trip-1',
      destinationId: 'dest-1',
      destinationName: 'Office',
      latitude: 52.52,
      longitude: 13.405,
      startedAt: DateTime(2026, 11, 26, 7, 40),
      endedAt: DateTime(2026, 11, 26, 8, 15),
      status: TripStatus.alarmTriggered,
      alarmTriggered: true,
      distanceMeters: 12400,
      arrivalRadiusMeters: 150,
      route: [
        TripPoint(
          latitude: 52.5,
          longitude: 13.38,
          recordedAt: DateTime(2026, 11, 26, 7, 40),
        ),
        TripPoint(
          latitude: 52.52,
          longitude: 13.405,
          recordedAt: DateTime(2026, 11, 26, 8, 15),
        ),
      ],
    ),
    TripModel(
      id: 'trip-2',
      destinationId: 'dest-2',
      destinationName: 'Gym',
      latitude: 52.49,
      longitude: 13.42,
      startedAt: DateTime(2026, 11, 25, 18, 5),
      endedAt: DateTime(2026, 11, 25, 18, 32),
      status: TripStatus.completed,
      distanceMeters: 4200,
    ),
  ];

  testWidgets('home light and tracking', (tester) async {
    final location = testLocation(name: 'Office');
    final container = await pumpScreen(
      tester,
      const HomeScreen(),
      locationRepository: FakeLocationRepository(locations: [location]),
    );
    await capture(tester, 'home_light');

    container.read(locationNotifierProvider.notifier).setSelectedLocation(0);
    await tester.pump();
    await capture(tester, 'home_ready_light');
  });

  testWidgets('home dark', (tester) async {
    await pumpScreen(
      tester,
      const HomeScreen(),
      dark: true,
      locationRepository: FakeLocationRepository(
        locations: [testLocation(name: 'Office')],
      ),
    );
    await capture(tester, 'home_dark');
  });

  testWidgets('home empty', (tester) async {
    await pumpScreen(tester, const HomeScreen());
    await capture(tester, 'home_empty');
  });

  testWidgets('add destination panel', (tester) async {
    await pumpScreen(
      tester,
      AddLocationScreen(initialPosition: testPosition()),
    );
    await capture(tester, 'add_destination_light');
  });

  testWidgets('alarm light and dark', (tester) async {
    final container = await pumpScreen(
      tester,
      const AlarmScreen(),
      locationRepository: FakeLocationRepository(locations: [testLocation()]),
    );
    container
        .read(alarmNotifierProvider.notifier)
        .trigger(testLocation(name: 'Office'));
    await tester.pump();
    await capture(tester, 'alarm_light');

    await pumpScreen(
      tester,
      const AlarmScreen(),
      dark: true,
      prepare: (container) {
        container
            .read(alarmNotifierProvider.notifier)
            .trigger(testLocation(name: 'Office'));
      },
    );
    await capture(tester, 'alarm_dark');
  });

  testWidgets('trip history', (tester) async {
    await pumpScreen(
      tester,
      const TripHistoryScreen(),
      tripRepository: FakeTripRepository(sampleTrips()),
    );
    await capture(tester, 'trip_history_light');
  });

  testWidgets('trip detail', (tester) async {
    await pumpScreen(
      tester,
      const TripDetailScreen(tripId: 'trip-1'),
      tripRepository: FakeTripRepository(sampleTrips()),
    );
    await capture(tester, 'trip_detail_light');
  });

  testWidgets('settings', (tester) async {
    await pumpScreen(tester, const SettingsScreen());
    await capture(tester, 'settings_light');
  });

  testWidgets('onboarding and permissions', (tester) async {
    await pumpScreen(tester, const OnboardingScreen());
    await capture(tester, 'onboarding_light');

    await pumpScreen(
      tester,
      const PermissionScreen(),
      permissionsRepository: FakePermissionsRepository(
        locationPermission: LocationPermission.always,
      ),
    );
    await capture(tester, 'permissions_light');
  });

  testWidgets('data management and diagnostics', (tester) async {
    await pumpScreen(
      tester,
      const DataManagementScreen(),
      tripRepository: FakeTripRepository(sampleTrips()),
    );
    await capture(tester, 'data_management_light');

    await pumpScreen(tester, const DiagnosticsScreen());
    await capture(tester, 'diagnostics_light');
  });

  testWidgets('settings dark', (tester) async {
    await pumpScreen(tester, const SettingsScreen(), dark: true);
    await capture(tester, 'settings_dark');
  });
}

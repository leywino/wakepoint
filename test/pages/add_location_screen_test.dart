import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/pages/add_location_screen.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';

import '../helpers/fakes.dart';
import '../helpers/widget_harness.dart';

void main() {
  late FakeLocationRepository locationRepository;

  setUp(() {
    mockToastChannel();
    locationRepository = FakeLocationRepository();
  });

  tearDown(clearToastChannel);

  final nameField = find.byKey(const Key('destination-name-field'));

  Future<ProviderContainer> pumpAddLocation(WidgetTester tester) async {
    final container = createTestContainer(
      locationRepository: locationRepository,
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: AddLocationScreen(initialPosition: testPosition()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    return container;
  }

  testWidgets('renders the search field and destination panel', (tester) async {
    await pumpAddLocation(tester);

    expect(find.text(labelAddLocation), findsOneWidget);
    expect(find.text(hintEnterPlace), findsOneWidget);
    expect(find.text('Save destination'), findsOneWidget);
    expect(nameField, findsOneWidget);
    expect(find.text('Suggested'), findsOneWidget);
  });

  testWidgets('save is disabled when the destination name is empty', (
    tester,
  ) async {
    await pumpAddLocation(tester);

    await tester.enterText(nameField, '');
    await tester.pump();

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Save destination'),
    );
    expect(button.onPressed, isNull);

    await tester.enterText(nameField, 'Work');
    await tester.pump();

    final enabled = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Save destination'),
    );
    expect(enabled.onPressed, isNotNull);
  });

  testWidgets('saving a new destination adds it to saved locations', (
    tester,
  ) async {
    final container = await pumpAddLocation(tester);

    await tester.enterText(nameField, 'Work');
    await tester.pump();
    await tester.tap(find.text('Save destination'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final locations = container.read(locationNotifierProvider).locations;
    expect(locations, hasLength(1));
    expect(locations.single.name, 'Work');
    expect(locationRepository.locations.single.name, 'Work');

    // Allow the success toast timer to expire.
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('transport changes update suggestions until radius is custom', (
    tester,
  ) async {
    await pumpAddLocation(tester);

    final initialSlider = tester.widget<Slider>(find.byType(Slider)).value;
    await tester.tap(find.text('Walking'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Suggested'), findsOneWidget);
    final walkingSlider = tester.widget<Slider>(find.byType(Slider)).value;
    expect(walkingSlider, isNot(initialSlider));

    await tester.ensureVisible(find.byType(Slider));
    await tester.pump();
    final sliderRect = tester.getRect(find.byType(Slider));
    await tester.tapAt(
      Offset(sliderRect.left + sliderRect.width * .6, sliderRect.center.dy),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Custom'), findsOneWidget);
    final customRadius = tester.widget<Slider>(find.byType(Slider)).value;

    await tester.tap(find.text('Train'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Custom'), findsOneWidget);
    expect(tester.widget<Slider>(find.byType(Slider)).value, customRadius);
  });

  testWidgets('editing keeps the original creation time', (tester) async {
    final createdAt = DateTime(2025, 4, 4);
    final existing = testLocation(name: 'Old', createdAt: createdAt);
    final container = createTestContainer(
      locationRepository: FakeLocationRepository(locations: [existing]),
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: AddLocationScreen(
            initialPosition: testPosition(),
            locationToEdit: existing,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text(labelEditLocation), findsOneWidget);
    expect(find.text('Save changes'), findsOneWidget);

    await tester.enterText(nameField, 'Updated');
    await tester.pump();
    await tester.tap(find.text('Save changes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final saved = container.read(locationNotifierProvider).locations.single;
    expect(saved.name, 'Updated');
    expect(saved.createdAt, createdAt);

    // Allow the success toast timer to expire.
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('editing a legacy destination without createdAt works', (
    tester,
  ) async {
    final existing = testLocation(name: 'Legacy', createdAt: null);
    final container = createTestContainer(
      locationRepository: FakeLocationRepository(locations: [existing]),
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: AddLocationScreen(
            initialPosition: testPosition(),
            locationToEdit: existing,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.enterText(nameField, 'Legacy renamed');
    await tester.pump();
    await tester.tap(find.text('Save changes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final saved = container.read(locationNotifierProvider).locations.single;
    expect(saved.name, 'Legacy renamed');

    await tester.pump(const Duration(seconds: 2));
  });
}

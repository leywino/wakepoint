import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/pages/settings_screen.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';

import '../helpers/fakes.dart';
import '../helpers/widget_harness.dart';

void main() {
  late FakeSettingsRepository settingsRepository;

  setUp(() {
    mockPermissionChannel(status: 1);
    settingsRepository = FakeSettingsRepository();
  });

  tearDown(clearPermissionChannel);

  Future<void> pumpSettings(WidgetTester tester) async {
    await tester.pumpWidget(
      wrapScreen(
        const SettingsScreen(),
        settingsRepository: settingsRepository,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // Let the app bar layout settle before interacting with the list.
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('renders settings sections and current theme', (tester) async {
    await pumpSettings(tester);

    expect(find.text(sectionSettings), findsOneWidget);
    expect(find.text(labelTheme), findsOneWidget);
    expect(find.text(valSystemDefault), findsOneWidget);
    expect(find.text(labelUnitSystem), findsOneWidget);
    expect(find.text(labelVibration), findsOneWidget);
  });

  testWidgets('changing the theme persists it', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.text(labelTheme));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text(titleSelectTheme), findsOneWidget);

    await tester.tap(find.text(valDarkMode));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(settingsRepository.state.theme, AppTheme.dark);
  });

  testWidgets('toggling vibration updates settings state', (tester) async {
    await pumpSettings(tester);

    expect(settingsRepository.state.enableAlarmVibration, isTrue);

    await tester.tap(find.text(labelVibration));
    await tester.pump();

    expect(settingsRepository.state.enableAlarmVibration, isFalse);
  });

  testWidgets('toggling persistent notifications updates settings state', (
    tester,
  ) async {
    await pumpSettings(tester);

    expect(settingsRepository.state.enablePersistentNotification, isTrue);

    await tester.scrollUntilVisible(
      find.text(labelPersistentNotification),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text(labelPersistentNotification));
    await tester.pumpAndSettle();
    await tester.tap(find.text(labelPersistentNotification));
    await tester.pump();

    expect(settingsRepository.state.enablePersistentNotification, isFalse);
  });
}

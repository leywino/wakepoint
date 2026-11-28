import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wakepoint/main.dart' as app;
import 'package:wakepoint/providers/location/geofence_repository.dart';

/// Device/emulator smoke test. It starts the real app bootstrap (diagnostics,
/// storage migration, provider scope) and waits for the first screen.
///
/// Run on a connected device or emulator:
///
///   flutter test integration_test/smoke_test.dart -d `deviceId`
///
/// This test does not move the device and does not assert on geofence
/// delivery. Arrival behaviour requires the manual matrix in
/// `docs/IOS_DEVICE_TESTING.md` / `docs/TRACKING_STATE_MACHINE.md`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('boots to a usable first screen', (tester) async {
    app.main();

    // pumpAndSettle is unreliable on a real device (animations, plugin
    // channels). Pump a bounded number of frames instead.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byType(MaterialApp).evaluate().isNotEmpty) break;
    }

    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('native geofencing channel answers capability and status', (
    tester,
  ) async {
    final repository = MethodChannelGeofenceRepository();

    final capability = await repository.capability();
    expect(capability.supported, isTrue);

    // Must answer without throwing, whether or not a trip is registered.
    final status = await repository.status();
    expect(status, isNotNull);

    expect(await repository.canUseFullScreenIntent(), isA<bool>());
    expect(await repository.consumePendingEvent(), isNull);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/pages/permission_screen.dart';
import 'package:wakepoint/providers/permissions/permission_repository.dart';

import '../helpers/fakes.dart';
import '../helpers/widget_harness.dart';

void main() {
  late FakePermissionsRepository permissionsRepository;

  setUp(() {
    permissionsRepository = FakePermissionsRepository();
  });

  Future<void> pumpPermission(WidgetTester tester) async {
    await tester.pumpWidget(
      wrapScreen(
        const PermissionScreen(),
        permissionsRepository: permissionsRepository,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('renders required and optional permission groups', (
    tester,
  ) async {
    await pumpPermission(tester);

    expect(find.text(titleWelcome), findsOneWidget);
    expect(find.text(labelRequired), findsOneWidget);
    expect(find.text(labelOptional), findsOneWidget);
    expect(find.text(permLocation), findsOneWidget);
    expect(find.text(permNotification), findsOneWidget);
    expect(find.text(btnGrant), findsNWidgets(3));
  });

  testWidgets('granting location permission updates the tile', (tester) async {
    await pumpPermission(tester);

    expect(find.byIcon(Icons.check), findsNothing);

    await tester.tap(find.text(btnGrant).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(permissionsRepository.locationPermission, LocationPermission.always);
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('get started is enabled when mandatory permissions are granted', (
    tester,
  ) async {
    permissionsRepository = FakePermissionsRepository(
      locationPermission: LocationPermission.always,
      notificationGranted: true,
    );

    await pumpPermission(tester);

    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, btnGetStarted),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('get started is disabled while permissions are missing', (
    tester,
  ) async {
    await pumpPermission(tester);

    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, btnGetStarted),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('permanently denied permission offers app settings', (
    tester,
  ) async {
    permissionsRepository = FakePermissionsRepository(
      locationRequestResult: PermissionRequestResult.permanentlyDenied,
    );

    await pumpPermission(tester);
    await tester.tap(find.text(btnGrant).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('$eyebrowStep1 $permLocation Required'), findsOneWidget);
    expect(find.text(btnOpenSettings), findsOneWidget);
  });
}

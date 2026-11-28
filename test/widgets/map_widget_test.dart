import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/widgets/map_widget.dart';

void main() {
  const channel = MethodChannel('com.leywin.wakepoint/maps');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('iOS map without an API key shows guidance instead of a crash', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'isConfigured') return false;
          return null;
        });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MapWidget(
            initialPosition: const LatLng(52.52, 13.405),
            onMapCreated: (_) {},
            isDark: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Map unavailable'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });
}

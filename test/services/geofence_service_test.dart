import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/services/geofence_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.leywin.wakepoint/geofencing');
  late List<MethodCall> calls;
  late Map<String, Object?> responses;

  setUp(() {
    calls = [];
    responses = {};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return responses[call.method];
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('register forwards trip details to the platform', () async {
    final service = GeofenceService();

    await service.register(
      tripId: 'trip-1',
      name: 'Home',
      latitude: 1.5,
      longitude: 2.5,
      arrivalRadiusMeters: 150,
      approachRadiusMeters: 5150,
    );

    final call = calls.single;
    expect(call.method, 'register');
    expect(call.arguments, {
      'name': 'Home',
      'tripId': 'trip-1',
      'latitude': 1.5,
      'longitude': 2.5,
      'arrivalRadius': 150.0,
      'approachRadius': 5150.0,
    });
  });

  test('remove calls the platform', () async {
    final service = GeofenceService();
    await service.remove();

    expect(calls.single.method, 'remove');
  });

  test('canUseFullScreenIntent reads the platform boolean', () async {
    responses['canUseFullScreenIntent'] = true;
    final service = GeofenceService();

    expect(await service.canUseFullScreenIntent(), isTrue);
    expect(calls.single.method, 'canUseFullScreenIntent');
  });

  test('consumePendingEvent returns platform event map', () async {
    responses['consumePendingEvent'] = {
      'type': 'arrival',
      'tripId': 'trip-1',
      'name': 'Home',
    };
    final service = GeofenceService();

    final event = await service.consumePendingEvent();

    expect(event?['type'], 'arrival');
  });

  test('status parses the native registration details', () async {
    responses['status'] = {
      'registered': true,
      'tripId': 'trip-1',
      'destinationName': 'Home',
      'arrivalRadiusMeters': 150.0,
      'authorizationStatus': 'always',
      'monitoredRegions': 2,
      'fullScreenIntentAllowed': true,
      'notificationsEnabled': false,
      'exactAlarmsAllowed': false,
      'lastEventAt': 1767225600000,
    };

    final status = await GeofenceService().status();

    expect(status?.registered, isTrue);
    expect(status?.destinationName, 'Home');
    expect(status?.registered, isTrue);
    expect(status?.monitoredRegions, 2);
    expect(status?.notificationsEnabled, isFalse);
    expect(status?.exactAlarmsAllowed, isFalse);
    expect(status?.lastEventAt?.millisecondsSinceEpoch, 1767225600000);
    expect(calls.single.method, 'status');
  });

  test('status is null when the platform does not implement it', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);

    expect(await GeofenceService().status(), isNull);
  });

  test('clearPendingEvent calls the platform', () async {
    await GeofenceService().clearPendingEvent();

    expect(calls.single.method, 'clearPendingEvent');
  });

  test('setEventHandler receives geofence events', () async {
    final service = GeofenceService();
    Map<String, dynamic>? received;

    service.setEventHandler((event) async {
      received = event;
    });

    const codec = StandardMethodCodec();
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          channel.name,
          codec.encodeMethodCall(
            const MethodCall('geofenceEvent', {
              'type': 'arrival',
              'tripId': 'trip-1',
              'name': 'Home',
            }),
          ),
          (_) {},
        );
    await Future<void>.delayed(Duration.zero);

    expect(received?['type'], 'arrival');
    expect(received?['tripId'], 'trip-1');
  });
}

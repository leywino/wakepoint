import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:wakepoint/services/notification_service.dart';
import 'package:wakepoint/utils/exceptions.dart';

import '../helpers/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  late List<MethodCall> calls;
  late bool fail;
  late bool exact;

  setUpAll(() {
    // The Flutter test binding does not register plugins automatically.
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    tzdata.initializeTimeZones();
  });

  setUp(() {
    calls = [];
    fail = false;
    exact = true;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (fail) {
            throw PlatformException(code: 'NOTIFICATION_FAILED');
          }
          if (call.method == 'canScheduleExactNotifications') return exact;
          return true;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('initializes once and stays initialized', () async {
    final service = LocalNotificationService();

    await service.initialize(onStopTracking: () async {});
    await service.initialize(onStopTracking: () async {});

    expect(calls.where((call) => call.method == 'initialize'), hasLength(1));
  });

  test('shows the tracking notification with a stop action', () async {
    final service = LocalNotificationService();
    await service.initialize(onStopTracking: () async {});

    await service.showTrackingNotification(testLocation(name: 'Office'));

    final show = calls.firstWhere((call) => call.method == 'show');
    final args = show.arguments as Map;
    expect(args['id'], trackingNotificationId);
    expect(args['title'], 'Monitoring Office');
    expect(args['body'], contains('approach your destination'));
  });

  test('cancels tracking and alarm notifications by id', () async {
    final service = LocalNotificationService();
    await service.initialize(onStopTracking: () async {});

    await service.cancelTrackingNotification();
    await service.cancelAlarmNotification();

    final cancels = calls
        .where((call) => call.method == 'cancel')
        .map((call) => (call.arguments as Map)['id'])
        .toList();
    expect(cancels, containsAll([trackingNotificationId, alarmNotificationId]));
  });

  test('wraps initialization failures in NotificationException', () async {
    fail = true;
    final service = LocalNotificationService();

    await expectLater(
      service.initialize(onStopTracking: () async {}),
      throwsA(isA<NotificationException>()),
    );
  });

  test('wraps show failures in NotificationException', () async {
    final service = LocalNotificationService();
    fail = true;

    await expectLater(
      service.showTrackingNotification(testLocation()),
      throwsA(isA<NotificationException>()),
    );
  });

  test(
    'schedules an exact snooze when the alarm permission is granted',
    () async {
      final service = LocalNotificationService();
      await service.initialize(onStopTracking: () async {});

      await service.scheduleSnooze(
        destination: testLocation(name: 'Office'),
        delay: const Duration(minutes: 5),
      );

      expect(_snoozeScheduleMode(calls), 'exactAllowWhileIdle');
    },
  );

  test('falls back to an inexact snooze without exact-alarm access', () async {
    exact = false;
    final service = LocalNotificationService();
    await service.initialize(onStopTracking: () async {});

    await service.scheduleSnooze(
      destination: testLocation(name: 'Office'),
      delay: const Duration(minutes: 5),
    );

    expect(_snoozeScheduleMode(calls), 'inexactAllowWhileIdle');
  });

  test('cancels native arrival and approach notifications', () async {
    final service = LocalNotificationService();
    await service.initialize(onStopTracking: () async {});

    await service.cancelArrivalNotification();

    final cancels = calls
        .where((call) => call.method == 'cancel')
        .map((call) => (call.arguments as Map)['id'])
        .toList();
    expect(
      cancels,
      containsAll([
        kGeofenceAlarmNotificationId,
        kGeofenceApproachNotificationId,
      ]),
    );
  });
}

String? _snoozeScheduleMode(List<MethodCall> calls) {
  final schedule = calls.firstWhere((call) => call.method == 'zonedSchedule');
  final args = schedule.arguments as Map;
  final specifics = args['platformSpecifics'] as Map;
  return specifics['scheduleMode'] as String?;
}

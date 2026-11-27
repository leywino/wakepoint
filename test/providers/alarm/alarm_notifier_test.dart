import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/providers/alarm/alarm_notifier.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';
import 'package:wakepoint/providers/trip/trip_repository.dart';
import 'package:wakepoint/services/notification_service.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeTripRepository tripRepository;
  late FakeNotificationService notifications;
  late ProviderContainer container;

  setUp(() {
    tripRepository = FakeTripRepository();
    notifications = FakeNotificationService();
    container = ProviderContainer(
      overrides: [
        tripRepositoryProvider.overrideWithValue(tripRepository),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
    );
    addTearDown(container.dispose);
  });

  test('trigger activates the alarm and marks the active trip', () {
    container
        .read(tripNotifierProvider.notifier)
        .startTrip(testLocation(name: 'Office'));

    container
        .read(alarmNotifierProvider.notifier)
        .trigger(testLocation(name: 'Office'));

    final alarm = container.read(alarmNotifierProvider);
    expect(alarm.isActive, isTrue);
    expect(alarm.destination?.name, 'Office');
    expect(
      container.read(tripNotifierProvider).activeTrip?.alarmTriggered,
      isTrue,
    );
  });

  test('trigger is ignored while a snooze is still pending', () async {
    final notifier = container.read(alarmNotifierProvider.notifier);
    notifier.trigger(testLocation(name: 'Office'));
    await notifier.snooze(const Duration(minutes: 2));

    notifier.trigger(testLocation(name: 'Office'));

    expect(container.read(alarmNotifierProvider).isActive, isFalse);
  });

  test('snooze schedules a platform alert and hides the alarm', () async {
    final notifier = container.read(alarmNotifierProvider.notifier);
    notifier.trigger(testLocation(name: 'Office'));

    final scheduled = await notifier.snooze(const Duration(minutes: 2));

    expect(scheduled, isNotNull);
    expect(notifications.lastSnoozeDelay, const Duration(minutes: 2));
    final alarm = container.read(alarmNotifierProvider);
    expect(alarm.isActive, isFalse);
    expect(alarm.snoozeCount, 1);
    expect(alarm.snoozeUntil, isNotNull);
  });

  test('checkSnoozeExpired re-presents a due snooze while tracking', () async {
    final notifier = container.read(alarmNotifierProvider.notifier);
    notifier.trigger(testLocation(name: 'Office'));
    await notifier.snooze(Duration.zero);

    notifier.checkSnoozeExpired(isTracking: true);

    final alarm = container.read(alarmNotifierProvider);
    expect(alarm.isActive, isTrue);
    expect(alarm.snoozeUntil, isNull);
  });

  test('checkSnoozeExpired clears the alarm once the trip stopped', () async {
    final notifier = container.read(alarmNotifierProvider.notifier);
    notifier.trigger(testLocation(name: 'Office'));
    await notifier.snooze(Duration.zero);

    notifier.checkSnoozeExpired(isTracking: false);

    final alarm = container.read(alarmNotifierProvider);
    expect(alarm.isActive, isFalse);
    expect(alarm.destination, isNull);
  });

  test('dismiss cancels the snooze notification and resets state', () async {
    final notifier = container.read(alarmNotifierProvider.notifier);
    notifier.trigger(testLocation(name: 'Office'));

    await notifier.dismiss();

    expect(notifications.cancelledSnooze, isTrue);
    expect(container.read(alarmNotifierProvider).isActive, isFalse);
  });
}

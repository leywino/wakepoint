import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/pages/alarm_screen.dart';
import 'package:wakepoint/providers/alarm/alarm_notifier.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';

import '../helpers/fakes.dart';
import '../helpers/widget_harness.dart';

void main() {
  late FakeAlarmService alarmService;
  late FakeNotificationService notificationService;
  late FakeGeofenceRepository geofenceRepository;

  setUp(() {
    mockToastChannel();
    alarmService = FakeAlarmService();
    notificationService = FakeNotificationService();
    geofenceRepository = FakeGeofenceRepository();
  });

  tearDown(clearToastChannel);

  Future<ProviderContainer> pumpAlarm(
    WidgetTester tester, {
    bool trigger = false,
    FakeSettingsRepository? settingsRepository,
  }) async {
    final container = createTestContainer(
      alarmService: alarmService,
      notificationService: notificationService,
      geofenceRepository: geofenceRepository,
      settingsRepository: settingsRepository,
    );
    addTearDown(container.dispose);

    if (trigger) {
      container
          .read(alarmNotifierProvider.notifier)
          .trigger(testLocation(name: 'Office'));
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AlarmScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    return container;
  }

  testWidgets('starts the alarm with the configured settings', (tester) async {
    await pumpAlarm(tester);

    expect(find.text(msgWakeUpNearStop), findsOneWidget);
    expect(find.text(btnStopAlarm), findsOneWidget);
    expect(alarmService.startCount, 1);
    expect(alarmService.lastSoundType, AlarmSoundType.ringtone);
    expect(alarmService.lastDuration, 30);
    expect(alarmService.lastVibrationEnabled, isTrue);
  });

  testWidgets('shows the triggered destination', (tester) async {
    await pumpAlarm(tester, trigger: true);

    expect(find.text('Office'), findsOneWidget);
  });

  testWidgets('shows the snooze count after a snooze', (tester) async {
    final container = await pumpAlarm(tester, trigger: true);
    await container
        .read(alarmNotifierProvider.notifier)
        .snooze(const Duration(minutes: 5));
    await tester.pump();

    expect(find.text('Snoozed once'), findsOneWidget);
  });

  testWidgets('respects reduced motion without an endless pulse', (
    tester,
  ) async {
    final container = createTestContainer(
      alarmService: alarmService,
      notificationService: notificationService,
      geofenceRepository: geofenceRepository,
    );
    addTearDown(container.dispose);
    container
        .read(alarmNotifierProvider.notifier)
        .trigger(testLocation(name: 'Office'));

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: AlarmScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    expect(find.text(msgWakeUpNearStop), findsOneWidget);
  });

  testWidgets('shows the arrival radius in imperial units', (tester) async {
    await pumpAlarm(
      tester,
      trigger: true,
      settingsRepository: FakeSettingsRepository(
        SettingsState.defaults().copyWith(
          preferredUnitSystem: UnitSystem.imperial,
        ),
      ),
    );

    expect(find.textContaining('164 yd'), findsOneWidget);
  });

  testWidgets('stops audio when backgrounded and resumes an active alarm', (
    tester,
  ) async {
    await pumpAlarm(tester, trigger: true);
    expect(alarmService.startCount, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(alarmService.stopCount, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(alarmService.startCount, 2);
  });

  testWidgets('stop button dismisses the alarm', (tester) async {
    final container = await pumpAlarm(tester, trigger: true);

    await tester.tap(find.text(btnStopAlarm));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(container.read(alarmNotifierProvider).isActive, isFalse);
    expect(geofenceRepository.removed, isTrue);
    expect(notificationService.cancelledTracking, isTrue);
  });
}

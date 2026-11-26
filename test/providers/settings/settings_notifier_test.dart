import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/providers/settings/settings_repository.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeSettingsRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeSettingsRepository();
    container = ProviderContainer(
      overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
  });

  test('build loads persisted settings', () {
    repository.state = const SettingsState(
      theme: AppTheme.dark,
      alarmSoundType: AlarmSoundType.alarm,
    );

    final state = container.read(settingsNotifierProvider);

    expect(state.theme, AppTheme.dark);
    expect(state.alarmSoundType, AlarmSoundType.alarm);
  });

  test('setters update in-memory state and persist', () async {
    final notifier = container.read(settingsNotifierProvider.notifier);

    await notifier.setTheme(AppTheme.light);
    await notifier.setPreferredUnitSystem(UnitSystem.imperial);
    await notifier.setEnableAlarmVibration(false);
    await notifier.setEnablePersistentNotification(false);
    await notifier.setUseOverlayAlarmFeature(true);
    await notifier.setNotificationDistanceThresholdKm(7.5);
    await notifier.setIsNotificationThresholdEnabled(true);
    await notifier.setAlarmPlaybackDurationSeconds(60);
    await notifier.setAlarmSoundType(AlarmSoundType.alarm);

    final state = container.read(settingsNotifierProvider);
    expect(state.theme, AppTheme.light);
    expect(state.preferredUnitSystem, UnitSystem.imperial);
    expect(state.enableAlarmVibration, isFalse);
    expect(state.enablePersistentNotification, isFalse);
    expect(state.useOverlayAlarmFeature, isTrue);
    expect(state.notificationDistanceThresholdKm, 7.5);
    expect(state.isNotificationThresholdEnabled, isTrue);
    expect(state.alarmPlaybackDurationSeconds, 60);
    expect(state.alarmSoundType, AlarmSoundType.alarm);
    expect(repository.state, state);
    expect(repository.saveCount, 9);
  });

  test('vibration pattern can be customized', () async {
    final notifier = container.read(settingsNotifierProvider.notifier);

    await notifier.setAlarmVibrationPattern(
      const [0, 100],
      intensities: const [200, 0],
    );

    expect(
      container.read(settingsNotifierProvider).alarmVibrationPattern,
      const [0, 100],
    );
    expect(
      container.read(settingsNotifierProvider).alarmVibrationIntensities,
      const [200, 0],
    );
  });
}

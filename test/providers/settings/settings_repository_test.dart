import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakepoint/providers/settings/settings_repository.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';

Future<SharedPreferences> prefsWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads defaults when nothing has been stored', () async {
    final repository = SharedPreferencesSettingsRepository(await prefsWith({}));

    final state = repository.load();

    expect(state.theme, AppTheme.system);
    expect(state.enableAlarmVibration, isTrue);
    expect(state.enablePersistentNotification, isTrue);
    expect(state.useOverlayAlarmFeature, isFalse);
    expect(state.notificationDistanceThresholdKm, 5.0);
    expect(state.isNotificationThresholdEnabled, isFalse);
    expect(state.preferredUnitSystem, UnitSystem.metric);
    expect(state.alarmPlaybackDurationSeconds, 30);
    expect(state.alarmSoundType, AlarmSoundType.ringtone);
    expect(state.alarmVibrationPattern, [0, 2000, 1000, 2000, 1000, 2000]);
  });

  test('round-trips every setting', () async {
    final prefs = await prefsWith({});
    final repository = SharedPreferencesSettingsRepository(prefs);
    const original = SettingsState(
      theme: AppTheme.dark,
      enableAlarmVibration: false,
      enablePersistentNotification: false,
      useOverlayAlarmFeature: true,
      notificationDistanceThresholdKm: 12.5,
      isNotificationThresholdEnabled: true,
      preferredUnitSystem: UnitSystem.imperial,
      alarmPlaybackDurationSeconds: 60,
      alarmSoundType: AlarmSoundType.alarm,
      alarmVibrationPattern: [0, 400, 200],
      alarmVibrationIntensities: [255, 120, 0],
    );

    await repository.save(original);
    final restored = SharedPreferencesSettingsRepository(prefs).load();

    expect(restored.theme, AppTheme.dark);
    expect(restored.enableAlarmVibration, isFalse);
    expect(restored.enablePersistentNotification, isFalse);
    expect(restored.useOverlayAlarmFeature, isTrue);
    expect(restored.notificationDistanceThresholdKm, 12.5);
    expect(restored.isNotificationThresholdEnabled, isTrue);
    expect(restored.preferredUnitSystem, UnitSystem.imperial);
    expect(restored.alarmPlaybackDurationSeconds, 60);
    expect(restored.alarmSoundType, AlarmSoundType.alarm);
    expect(restored.alarmVibrationPattern, [0, 400, 200]);
    expect(restored.alarmVibrationIntensities, [255, 120, 0]);
  });

  test('falls back to defaults for invalid enum indexes', () async {
    final repository = SharedPreferencesSettingsRepository(
      await prefsWith({
        'app_theme': 99,
        'preferred_unit_system': -1,
        'alarm_sound_type': 42,
      }),
    );

    final state = repository.load();

    expect(state.theme, AppTheme.system);
    expect(state.preferredUnitSystem, UnitSystem.metric);
    expect(state.alarmSoundType, AlarmSoundType.ringtone);
  });

  test('ignores non-numeric vibration values', () async {
    final repository = SharedPreferencesSettingsRepository(
      await prefsWith({
        'alarm_vibration_pattern': ['0', 'not-a-number', '500'],
      }),
    );

    expect(repository.load().alarmVibrationPattern, [0, 500]);
  });
}

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/utils/exceptions.dart';
import 'package:wakepoint/utils/logger.dart';

part 'settings_repository.g.dart';

/// Storage abstraction for settings so notifiers can be tested without
/// SharedPreferences.
abstract class SettingsRepository {
  SettingsState load();

  Future<void> save(SettingsState state);
}

class SharedPreferencesSettingsRepository implements SettingsRepository {
  SharedPreferencesSettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  @override
  SettingsState load() {
    try {
      return SettingsState(
        theme: _enumAt(
          AppTheme.values,
          _prefs.getInt('app_theme'),
          AppTheme.system,
        ),
        // Users upgrading from versions that predate onboarding already
        // completed the old first-launch permission screen, so do not show
        // onboarding to them again.
        onboardingCompleted:
            _prefs.getBool('onboarding_completed') ??
            _prefs.getBool('first_launch_completed') ??
            false,
        routeRecordingEnabled:
            _prefs.getBool('route_recording_enabled') ?? false,
        enableAlarmVibration: _prefs.getBool('enable_alarm_vibration') ?? true,
        enablePersistentNotification:
            _prefs.getBool('enable_persistent_notification') ?? true,
        useOverlayAlarmFeature:
            _prefs.getBool('use_overlay_alarm_feature') ?? false,
        notificationDistanceThresholdKm:
            _prefs.getDouble('notification_distance_threshold_km') ?? 5.0,
        isNotificationThresholdEnabled:
            _prefs.getBool('is_notification_threshold_enabled') ?? false,
        preferredUnitSystem: _enumAt(
          UnitSystem.values,
          _prefs.getInt('preferred_unit_system'),
          UnitSystem.metric,
        ),
        alarmPlaybackDurationSeconds:
            _prefs.getInt('alarm_playback_duration_seconds') ?? 30,
        alarmSoundType: _enumAt(
          AlarmSoundType.values,
          _prefs.getInt('alarm_sound_type'),
          AlarmSoundType.ringtone,
        ),
        alarmVibrationPattern: _intList(
          _prefs.getStringList('alarm_vibration_pattern'),
          const [0, 2000, 1000, 2000, 1000, 2000],
        ),
        alarmVibrationIntensities: _intList(
          _prefs.getStringList('alarm_vibration_intensities'),
          const [255, 255, 0, 255, 0, 255],
        ),
      );
    } catch (error, stackTrace) {
      throw StorageException(
        'Unable to read settings',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> save(SettingsState state) async {
    try {
      await Future.wait([
        _prefs.setInt('app_theme', state.theme.index),
        _prefs.setBool('onboarding_completed', state.onboardingCompleted),
        _prefs.setBool('route_recording_enabled', state.routeRecordingEnabled),
        _prefs.setBool('enable_alarm_vibration', state.enableAlarmVibration),
        _prefs.setBool(
          'enable_persistent_notification',
          state.enablePersistentNotification,
        ),
        _prefs.setBool(
          'use_overlay_alarm_feature',
          state.useOverlayAlarmFeature,
        ),
        _prefs.setDouble(
          'notification_distance_threshold_km',
          state.notificationDistanceThresholdKm,
        ),
        _prefs.setBool(
          'is_notification_threshold_enabled',
          state.isNotificationThresholdEnabled,
        ),
        _prefs.setInt('preferred_unit_system', state.preferredUnitSystem.index),
        _prefs.setInt(
          'alarm_playback_duration_seconds',
          state.alarmPlaybackDurationSeconds,
        ),
        _prefs.setInt('alarm_sound_type', state.alarmSoundType.index),
        _prefs.setStringList(
          'alarm_vibration_pattern',
          state.alarmVibrationPattern.map((v) => v.toString()).toList(),
        ),
        _prefs.setStringList(
          'alarm_vibration_intensities',
          state.alarmVibrationIntensities.map((v) => v.toString()).toList(),
        ),
      ]);
    } catch (error, stackTrace) {
      log('Unable to persist settings: $error', tag: 'SettingsRepository');
      throw StorageException(
        'Unable to persist settings',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  T _enumAt<T>(List<T> values, int? index, T fallback) {
    if (index == null || index < 0 || index >= values.length) return fallback;
    return values[index];
  }

  List<int> _intList(List<String>? values, List<int> fallback) {
    if (values == null) return fallback;
    return values.map(int.tryParse).whereType<int>().toList();
  }
}

@Riverpod(keepAlive: true)
SettingsRepository settingsRepository(Ref ref) {
  return SharedPreferencesSettingsRepository(
    ref.watch(sharedPreferencesProvider),
  );
}

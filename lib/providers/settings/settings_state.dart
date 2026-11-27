import 'package:freezed_annotation/freezed_annotation.dart';

part 'settings_state.freezed.dart';

enum AppTheme { system, light, dark }

enum UnitSystem { metric, imperial }

enum AlarmSoundType { ringtone, alarm }

/// Immutable snapshot of every user-configurable setting.
@freezed
abstract class SettingsState with _$SettingsState {
  const SettingsState._();

  const factory SettingsState({
    @Default(AppTheme.system) AppTheme theme,
    @Default(false) bool onboardingCompleted,
    @Default(false) bool routeRecordingEnabled,
    @Default(true) bool enableAlarmVibration,
    @Default(true) bool enablePersistentNotification,
    @Default(false) bool useOverlayAlarmFeature,
    @Default(5.0) double notificationDistanceThresholdKm,
    @Default(false) bool isNotificationThresholdEnabled,
    @Default(UnitSystem.metric) UnitSystem preferredUnitSystem,
    @Default(30) int alarmPlaybackDurationSeconds,
    @Default(AlarmSoundType.ringtone) AlarmSoundType alarmSoundType,
    @Default(<int>[0, 2000, 1000, 2000, 1000, 2000])
    List<int> alarmVibrationPattern,
    @Default(<int>[255, 255, 0, 255, 0, 255])
    List<int> alarmVibrationIntensities,
  }) = _SettingsState;

  static SettingsState defaults() => const SettingsState();
}

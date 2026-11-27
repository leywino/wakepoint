import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/providers/settings/settings_repository.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/utils/error_handler.dart';

part 'settings_notifier.g.dart';

/// Owns the user's settings and persists every change through
/// [SettingsRepository].
@Riverpod(keepAlive: true, name: 'settingsNotifierProvider')
class SettingsNotifier extends _$SettingsNotifier {
  @override
  SettingsState build() {
    return ref.watch(settingsRepositoryProvider).load();
  }

  Future<void> setTheme(AppTheme theme) =>
      _update(state.copyWith(theme: theme));

  Future<void> completeOnboarding() =>
      _update(state.copyWith(onboardingCompleted: true));

  Future<void> resetOnboarding() =>
      _update(state.copyWith(onboardingCompleted: false));

  Future<void> setRouteRecordingEnabled(bool enable) =>
      _update(state.copyWith(routeRecordingEnabled: enable));

  Future<void> setEnableAlarmVibration(bool enable) =>
      _update(state.copyWith(enableAlarmVibration: enable));

  Future<void> setEnablePersistentNotification(bool enable) =>
      _update(state.copyWith(enablePersistentNotification: enable));

  Future<void> setUseOverlayAlarmFeature(bool enable) =>
      _update(state.copyWith(useOverlayAlarmFeature: enable));

  Future<void> setNotificationDistanceThresholdKm(double threshold) =>
      _update(state.copyWith(notificationDistanceThresholdKm: threshold));

  Future<void> setIsNotificationThresholdEnabled(bool enable) =>
      _update(state.copyWith(isNotificationThresholdEnabled: enable));

  Future<void> setPreferredUnitSystem(UnitSystem system) =>
      _update(state.copyWith(preferredUnitSystem: system));

  Future<void> setAlarmPlaybackDurationSeconds(int seconds) =>
      _update(state.copyWith(alarmPlaybackDurationSeconds: seconds));

  Future<void> setAlarmSoundType(AlarmSoundType type) =>
      _update(state.copyWith(alarmSoundType: type));

  Future<void> setAlarmVibrationPattern(
    List<int> pattern, {
    List<int>? intensities,
  }) => _update(
    state.copyWith(
      alarmVibrationPattern: pattern,
      alarmVibrationIntensities: intensities ?? state.alarmVibrationIntensities,
    ),
  );

  Future<void> _update(SettingsState next) async {
    state = next;
    try {
      await ref.read(settingsRepositoryProvider).save(next);
    } catch (error, stackTrace) {
      // The in-memory state stays authoritative for this session; storage
      // failures are reported without rolling back the user's choice.
      ErrorHandler.reportAndNotify(
        error,
        stackTrace: stackTrace,
        tag: 'SettingsNotifier',
      );
    }
  }
}

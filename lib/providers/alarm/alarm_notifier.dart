import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';
import 'package:wakepoint/services/notification_service.dart';
import 'package:wakepoint/utils/error_handler.dart';

part 'alarm_notifier.freezed.dart';
part 'alarm_notifier.g.dart';

@freezed
abstract class AlarmState with _$AlarmState {
  const AlarmState._();

  const factory AlarmState({
    @Default(false) bool isActive,
    LocationModel? destination,
    DateTime? triggeredAt,
    @Default(0) int snoozeCount,
    DateTime? snoozeUntil,
  }) = _AlarmState;

  bool get isSnoozed =>
      snoozeUntil != null && DateTime.now().isBefore(snoozeUntil!);
}

/// Holds the destination that triggered the wake-up alarm. Screens listen to
/// this provider instead of registering a callback on the tracking provider.
@Riverpod(keepAlive: true, name: 'alarmNotifierProvider')
class AlarmNotifier extends _$AlarmNotifier {
  @override
  AlarmState build() => const AlarmState();

  NotificationService get _notifications =>
      ref.read(notificationServiceProvider);

  void trigger(LocationModel destination) {
    if (state.isActive) return;
    final snoozeUntil = state.snoozeUntil;
    if (snoozeUntil != null && DateTime.now().isBefore(snoozeUntil)) {
      return;
    }
    state = AlarmState(
      isActive: true,
      destination: destination,
      triggeredAt: DateTime.now(),
      snoozeCount: state.snoozeCount,
    );
    ref.read(tripNotifierProvider.notifier).markAlarmTriggered();
  }

  /// Used by diagnostics. Deliberately does not touch trip history.
  void triggerTest(LocationModel destination) {
    state = AlarmState(
      isActive: true,
      destination: destination,
      triggeredAt: DateTime.now(),
    );
  }

  /// Stops the current presentation and schedules a platform alert. Tracking
  /// continues while snoozed; the arrival boundary is not widened or moved.
  Future<DateTime?> snooze(Duration duration) async {
    final destination = state.destination;
    if (destination == null) return null;
    try {
      final scheduled = await _notifications.scheduleSnooze(
        destination: destination,
        delay: duration,
      );
      // The platform arrival notification is still posted at this point. It
      // must not keep ringing or sit in the shade while the user waits for the
      // snoozed alert.
      try {
        await _notifications.cancelArrivalNotification();
      } catch (error, stackTrace) {
        ErrorHandler.report(
          error,
          stackTrace: stackTrace,
          tag: 'AlarmNotifier',
        );
      }
      state = AlarmState(
        isActive: false,
        destination: destination,
        snoozeUntil: scheduled,
        snoozeCount: state.snoozeCount + 1,
      );
      return scheduled;
    } catch (error, stackTrace) {
      ErrorHandler.reportAndNotify(
        error,
        stackTrace: stackTrace,
        tag: 'AlarmNotifier',
      );
      return null;
    }
  }

  /// Called when the app resumes. If the snoozed alert is due while WakePoint
  /// is still tracking, re-present the in-app alarm.
  void checkSnoozeExpired({required bool isTracking}) {
    final until = state.snoozeUntil;
    if (until == null || DateTime.now().isBefore(until)) return;
    final destination = state.destination;
    if (destination == null || !isTracking) {
      state = const AlarmState();
      return;
    }
    state = state.copyWith(
      isActive: true,
      triggeredAt: DateTime.now(),
      snoozeUntil: null,
    );
  }

  Future<void> dismiss() async {
    if (!state.isActive && state.snoozeUntil == null) return;
    try {
      await _notifications.cancelSnooze();
      await _notifications.cancelArrivalNotification();
    } catch (error, stackTrace) {
      ErrorHandler.report(error, stackTrace: stackTrace, tag: 'AlarmNotifier');
    }
    state = const AlarmState();
  }
}

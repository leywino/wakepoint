import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';

part 'alarm_notifier.freezed.dart';
part 'alarm_notifier.g.dart';

@freezed
abstract class AlarmState with _$AlarmState {
  const AlarmState._();

  const factory AlarmState({
    @Default(false) bool isActive,
    LocationModel? destination,
    DateTime? triggeredAt,
  }) = _AlarmState;
}

/// Holds the destination that triggered the wake-up alarm. Screens listen to
/// this provider instead of registering a callback on the tracking provider.
@Riverpod(keepAlive: true, name: 'alarmNotifierProvider')
class AlarmNotifier extends _$AlarmNotifier {
  @override
  AlarmState build() => const AlarmState();

  void trigger(LocationModel destination) {
    if (state.isActive) return;
    state = AlarmState(
      isActive: true,
      destination: destination,
      triggeredAt: DateTime.now(),
    );
    ref.read(tripNotifierProvider.notifier).markAlarmTriggered();
  }

  void dismiss() {
    if (!state.isActive) return;
    state = const AlarmState();
  }
}

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/providers/trip/trip_repository.dart';
import 'package:wakepoint/utils/error_handler.dart';

part 'trip_notifier.freezed.dart';
part 'trip_notifier.g.dart';

const int kMaxTripHistory = 50;

@freezed
abstract class TripState with _$TripState {
  const TripState._();

  const factory TripState({
    @Default(<TripModel>[]) List<TripModel> history,
    TripModel? activeTrip,
  }) = _TripState;
}

/// Records trip history while a destination is being monitored.
@Riverpod(keepAlive: true, name: 'tripNotifierProvider')
class TripNotifier extends _$TripNotifier {
  @override
  TripState build() {
    return TripState(history: ref.watch(tripRepositoryProvider).loadHistory());
  }

  TripRepository get _repository => ref.read(tripRepositoryProvider);

  TripModel startTrip(LocationModel destination) {
    final now = DateTime.now();
    final trip = TripModel(
      id: '${now.toIso8601String()}-${destination.name}',
      destinationName: destination.name,
      latitude: destination.latitude,
      longitude: destination.longitude,
      startedAt: now,
    );
    state = state.copyWith(activeTrip: trip);
    return trip;
  }

  Future<void> completeActiveTrip({bool alarmTriggered = false}) async {
    final active = state.activeTrip;
    if (active == null) return;
    final completed = active.copyWith(
      endedAt: DateTime.now(),
      alarmTriggered: alarmTriggered,
    );
    final history = [
      completed,
      ...state.history,
    ].take(kMaxTripHistory).toList();
    state = TripState(history: history);
    await _persist();
  }

  Future<void> markAlarmTriggered() async {
    final active = state.activeTrip;
    if (active == null || active.alarmTriggered) return;
    state = state.copyWith(activeTrip: active.copyWith(alarmTriggered: true));
  }

  Future<void> addTrip(TripModel trip) async {
    final history = [trip, ...state.history].take(kMaxTripHistory).toList();
    state = state.copyWith(history: history);
    await _persist();
  }

  Future<void> removeTripAt(int index) async {
    if (index < 0 || index >= state.history.length) return;
    final history = [...state.history]..removeAt(index);
    state = state.copyWith(history: history);
    await _persist();
  }

  Future<void> clearHistory() async {
    state = state.copyWith(history: const []);
    await _persist();
  }

  Future<void> _persist() async {
    try {
      await _repository.saveHistory(state.history);
    } catch (error, stackTrace) {
      ErrorHandler.reportAndNotify(
        error,
        stackTrace: stackTrace,
        tag: 'TripNotifier',
      );
    }
  }
}

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/providers/trip/trip_repository.dart';
import 'package:wakepoint/utils/error_handler.dart';
import 'package:wakepoint/utils/id_generator.dart';

part 'trip_notifier.freezed.dart';
part 'trip_notifier.g.dart';

const int kMaxTripHistory = 200;

/// Hard ceiling on breadcrumbs stored per trip.
///
/// Route points are persisted as JSON, so an unbounded route for a long trip
/// would grow the stored history without limit. The most recent points are
/// kept; the recorded distance is calculated independently and is unaffected.
const int kMaxRoutePointsPerTrip = 2000;

List<TripPoint> _boundedRoute(List<TripPoint> route) =>
    route.length <= kMaxRoutePointsPerTrip
    ? route
    : route.sublist(route.length - kMaxRoutePointsPerTrip);

@freezed
abstract class TripState with _$TripState {
  const TripState._();

  const factory TripState({
    @Default(<TripModel>[]) List<TripModel> history,
    TripModel? activeTrip,
  }) = _TripState;

  TripModel? tripById(String id) {
    for (final trip in history) {
      if (trip.id == id) return trip;
    }
    return null;
  }
}

/// Records trip history while a destination is being monitored.
@Riverpod(keepAlive: true, name: 'tripNotifierProvider')
class TripNotifier extends _$TripNotifier {
  @override
  TripState build() {
    final repository = ref.watch(tripRepositoryProvider);
    return TripState(
      history: repository.loadHistory(),
      activeTrip: repository.loadActiveTrip(),
    );
  }

  TripRepository get _repository => ref.read(tripRepositoryProvider);

  /// Creates the active trip exactly once. Calling this twice for the same
  /// destination returns the existing trip instead of duplicating history.
  TripModel startTrip(LocationModel destination) {
    final active = state.activeTrip;
    if (active != null && active.isActive) {
      final sameDestination =
          active.destinationId == destination.stableId ||
          (active.destinationId == null &&
              active.destinationName == destination.name &&
              active.latitude == destination.latitude &&
              active.longitude == destination.longitude);
      if (sameDestination) return active;
    }
    final trip = TripModel(
      id: generateId(),
      destinationId: destination.stableId,
      destinationName: destination.name,
      latitude: destination.latitude,
      longitude: destination.longitude,
      transportMode: destination.transportMode,
      arrivalRadiusMeters: destination.radius,
      startedAt: DateTime.now(),
    );
    state = state.copyWith(activeTrip: trip);
    _persistActive();
    return trip;
  }

  /// Completes the active trip. [alarmTriggered] is kept for backwards
  /// compatibility with existing call sites and tests; [status] wins when
  /// supplied.
  Future<void> completeActiveTrip({
    bool alarmTriggered = false,
    TripStatus? status,
    double? distanceMeters,
    List<TripPoint>? route,
  }) async {
    final active = state.activeTrip;
    if (active == null) return;
    final resolvedStatus =
        status ??
        (alarmTriggered ? TripStatus.alarmTriggered : TripStatus.completed);
    final completed = active.copyWith(
      endedAt: DateTime.now(),
      alarmTriggered: resolvedStatus == TripStatus.alarmTriggered,
      status: resolvedStatus,
      distanceMeters: distanceMeters,
      route: route == null ? null : _boundedRoute(route),
    );
    final history = [
      completed,
      ...state.history,
    ].take(kMaxTripHistory).toList();
    state = TripState(history: history);
    await _persist();
    await _persistActive();
  }

  /// Manual user cancellation. Kept separate from [completeActiveTrip] so the
  /// recorded status is honest.
  Future<void> cancelActiveTrip({
    double? distanceMeters,
    List<TripPoint>? route,
  }) => completeActiveTrip(
    status: TripStatus.cancelled,
    distanceMeters: distanceMeters,
    route: route,
  );

  /// Persists breadcrumbs while a trip is active so process death does not
  /// lose the recorded path. Does nothing when no trip is active.
  Future<void> updateActiveRoute({
    required List<TripPoint> route,
    required double? distanceMeters,
  }) async {
    final active = state.activeTrip;
    if (active == null || !active.isActive) return;
    state = state.copyWith(
      activeTrip: active.copyWith(
        route: List.unmodifiable(_boundedRoute(route)),
        distanceMeters: distanceMeters,
      ),
    );
    await _persistActive();
  }

  Future<void> markAlarmTriggered() async {
    final active = state.activeTrip;
    if (active == null || active.alarmTriggered) return;
    state = state.copyWith(
      activeTrip: active.copyWith(
        alarmTriggered: true,
        status: TripStatus.alarmTriggered,
      ),
    );
    await _persistActive();
  }

  Future<void> addTrip(TripModel trip) async {
    // Idempotent import path: a trip id already in history is skipped.
    if (state.tripById(trip.id) != null) return;
    final bounded = trip.copyWith(route: _boundedRoute(trip.route));
    final history = [bounded, ...state.history].take(kMaxTripHistory).toList();
    state = state.copyWith(history: history);
    await _persist();
  }

  Future<void> removeTripAt(int index) async {
    if (index < 0 || index >= state.history.length) return;
    final history = [...state.history]..removeAt(index);
    state = state.copyWith(history: history);
    await _persist();
  }

  Future<void> removeTripById(String id) async {
    final history = state.history.where((trip) => trip.id != id).toList();
    if (history.length == state.history.length) return;
    state = state.copyWith(history: history);
    await _persist();
  }

  Future<void> clearHistory() async {
    state = state.copyWith(history: const []);
    await _persist();
  }

  /// Replaces history wholesale after a validated import.
  Future<void> replaceHistory(List<TripModel> trips) async {
    final sorted =
        trips
            .map((trip) => trip.copyWith(route: _boundedRoute(trip.route)))
            .toList()
          ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    state = state.copyWith(history: sorted.take(kMaxTripHistory).toList());
    await _persist();
  }

  Future<void> clearAll() async {
    state = const TripState();
    try {
      await _repository.clear();
    } catch (error, stackTrace) {
      ErrorHandler.reportAndNotify(
        error,
        stackTrace: stackTrace,
        tag: 'TripNotifier',
      );
    }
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

  Future<void> _persistActive() async {
    try {
      await _repository.saveActiveTrip(state.activeTrip);
    } catch (error, stackTrace) {
      ErrorHandler.report(error, stackTrace: stackTrace, tag: 'TripNotifier');
    }
  }
}

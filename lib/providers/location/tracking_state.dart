import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:geolocator/geolocator.dart';

part 'tracking_state.freezed.dart';

@freezed
abstract class TrackingState with _$TrackingState {
  const TrackingState._();

  const factory TrackingState({
    @Default(false) bool isTracking,
    @Default(false) bool isInitializing,
    String? activeTripId,
    Position? lastKnownPosition,
    String? errorMessage,
    @Default(false) bool isApproaching,
    double? lastEventDistanceMeters,
    DateTime? lastEventAt,
  }) = _TrackingState;

  /// The last position observed while starting a trip. Unlike the old
  /// provider, this remains available during tracking instead of returning
  /// null.
  Position? get currentPosition => lastKnownPosition;

  bool get hasFreshDistance =>
      lastEventDistanceMeters != null &&
      lastEventAt != null &&
      DateTime.now().difference(lastEventAt!) < const Duration(minutes: 15);
}

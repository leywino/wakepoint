import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:geolocator/geolocator.dart';

part 'tracking_state.freezed.dart';

/// Why the last start attempt failed, so the UI can offer the right action.
enum TrackingErrorKind { generic, notificationPermission }

@freezed
abstract class TrackingState with _$TrackingState {
  const TrackingState._();

  const factory TrackingState({
    @Default(false) bool isTracking,
    @Default(false) bool isInitializing,
    String? activeTripId,
    Position? lastKnownPosition,
    String? errorMessage,
    TrackingErrorKind? errorKind,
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

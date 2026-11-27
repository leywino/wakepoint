// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tracking_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the active trip lifecycle: starting/stopping monitoring, restoring a
/// trip after a cold start, and translating geofence events into alarms.
///
/// This is the single authoritative arrival path. Geofence events and any
/// future location-update path must call [_handleGeofenceEvent] rather than
/// triggering the alarm directly.

@ProviderFor(TrackingNotifier)
final trackingNotifierProvider = TrackingNotifierProvider._();

/// Owns the active trip lifecycle: starting/stopping monitoring, restoring a
/// trip after a cold start, and translating geofence events into alarms.
///
/// This is the single authoritative arrival path. Geofence events and any
/// future location-update path must call [_handleGeofenceEvent] rather than
/// triggering the alarm directly.
final class TrackingNotifierProvider
    extends $NotifierProvider<TrackingNotifier, TrackingState> {
  /// Owns the active trip lifecycle: starting/stopping monitoring, restoring a
  /// trip after a cold start, and translating geofence events into alarms.
  ///
  /// This is the single authoritative arrival path. Geofence events and any
  /// future location-update path must call [_handleGeofenceEvent] rather than
  /// triggering the alarm directly.
  TrackingNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trackingNotifierProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trackingNotifierHash();

  @$internal
  @override
  TrackingNotifier create() => TrackingNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TrackingState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TrackingState>(value),
    );
  }
}

String _$trackingNotifierHash() => r'8908a58f93f4bbd102daad25dbd296264269271a';

/// Owns the active trip lifecycle: starting/stopping monitoring, restoring a
/// trip after a cold start, and translating geofence events into alarms.
///
/// This is the single authoritative arrival path. Geofence events and any
/// future location-update path must call [_handleGeofenceEvent] rather than
/// triggering the alarm directly.

abstract class _$TrackingNotifier extends $Notifier<TrackingState> {
  TrackingState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TrackingState, TrackingState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TrackingState, TrackingState>,
              TrackingState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

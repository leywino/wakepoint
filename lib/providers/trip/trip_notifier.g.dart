// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'trip_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Records trip history while a destination is being monitored.

@ProviderFor(TripNotifier)
final tripNotifierProvider = TripNotifierProvider._();

/// Records trip history while a destination is being monitored.
final class TripNotifierProvider
    extends $NotifierProvider<TripNotifier, TripState> {
  /// Records trip history while a destination is being monitored.
  TripNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tripNotifierProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tripNotifierHash();

  @$internal
  @override
  TripNotifier create() => TripNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TripState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TripState>(value),
    );
  }
}

String _$tripNotifierHash() => r'eb97be20d90309cb929dc27b9cf6a5ab942d13b2';

/// Records trip history while a destination is being monitored.

abstract class _$TripNotifier extends $Notifier<TripState> {
  TripState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TripState, TripState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TripState, TripState>,
              TripState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

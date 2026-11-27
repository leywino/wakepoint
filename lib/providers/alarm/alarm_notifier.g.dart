// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'alarm_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Holds the destination that triggered the wake-up alarm. Screens listen to
/// this provider instead of registering a callback on the tracking provider.

@ProviderFor(AlarmNotifier)
final alarmNotifierProvider = AlarmNotifierProvider._();

/// Holds the destination that triggered the wake-up alarm. Screens listen to
/// this provider instead of registering a callback on the tracking provider.
final class AlarmNotifierProvider
    extends $NotifierProvider<AlarmNotifier, AlarmState> {
  /// Holds the destination that triggered the wake-up alarm. Screens listen to
  /// this provider instead of registering a callback on the tracking provider.
  AlarmNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'alarmNotifierProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$alarmNotifierHash();

  @$internal
  @override
  AlarmNotifier create() => AlarmNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AlarmState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AlarmState>(value),
    );
  }
}

String _$alarmNotifierHash() => r'616af289c4391f6e913e5d44c7ffeccbebd806f9';

/// Holds the destination that triggered the wake-up alarm. Screens listen to
/// this provider instead of registering a callback on the tracking provider.

abstract class _$AlarmNotifier extends $Notifier<AlarmState> {
  AlarmState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AlarmState, AlarmState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AlarmState, AlarmState>,
              AlarmState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

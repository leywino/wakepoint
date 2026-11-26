// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'geofence_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(geofenceRepository)
final geofenceRepositoryProvider = GeofenceRepositoryProvider._();

final class GeofenceRepositoryProvider
    extends
        $FunctionalProvider<
          GeofenceRepository,
          GeofenceRepository,
          GeofenceRepository
        >
    with $Provider<GeofenceRepository> {
  GeofenceRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'geofenceRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$geofenceRepositoryHash();

  @$internal
  @override
  $ProviderElement<GeofenceRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GeofenceRepository create(Ref ref) {
    return geofenceRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GeofenceRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GeofenceRepository>(value),
    );
  }
}

String _$geofenceRepositoryHash() =>
    r'6d1bbd60552ec018763436714c8a9861adef90c1';

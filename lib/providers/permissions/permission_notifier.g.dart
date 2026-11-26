// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'permission_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(PermissionNotifier)
final permissionNotifierProvider = PermissionNotifierProvider._();

final class PermissionNotifierProvider
    extends $AsyncNotifierProvider<PermissionNotifier, PermissionState> {
  PermissionNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'permissionNotifierProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$permissionNotifierHash();

  @$internal
  @override
  PermissionNotifier create() => PermissionNotifier();
}

String _$permissionNotifierHash() =>
    r'a0bb826c9f53f832065c7ca1eb9a6c8c09e2f980';

abstract class _$PermissionNotifier extends $AsyncNotifier<PermissionState> {
  FutureOr<PermissionState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<PermissionState>, PermissionState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PermissionState>, PermissionState>,
              AsyncValue<PermissionState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

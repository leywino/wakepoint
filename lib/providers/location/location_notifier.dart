import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/providers/location/location_repository.dart';
import 'package:wakepoint/providers/location/location_state.dart';
import 'package:wakepoint/utils/error_handler.dart';
import 'package:wakepoint/utils/id_generator.dart';
import 'package:wakepoint/utils/logger.dart';

part 'location_notifier.g.dart';

/// Manages the list of saved destinations and the selected trip.
@Riverpod(keepAlive: true, name: 'locationNotifierProvider')
class LocationNotifier extends _$LocationNotifier {
  @override
  LocationState build() {
    return LocationState(
      locations: ref.watch(locationRepositoryProvider).loadLocations(),
    );
  }

  LocationRepository get _repository => ref.read(locationRepositoryProvider);

  Future<void> addLocation(LocationModel location) async {
    final withIdentity = location.copyWith(
      createdAt: location.createdAt ?? DateTime.now(),
      id: location.id ?? generateId(),
    );
    state = state.copyWith(locations: [...state.locations, withIdentity]);
    await _persist();
  }

  /// Replaces a destination identified by its original [createdAt]. The
  /// original creation time is always preserved so trip ids stay stable.
  Future<bool> editLocation(
    DateTime createdAt,
    LocationModel updatedLocation,
  ) async {
    final index = state.locations.indexWhere(
      (loc) => loc.createdAt == createdAt,
    );
    if (index == -1) {
      log(
        'Attempted to edit location with unknown createdAt: $createdAt',
        tag: 'LocationNotifier',
      );
      return false;
    }
    final locations = [...state.locations];
    locations[index] = updatedLocation.copyWith(
      createdAt: createdAt,
      id: updatedLocation.id ?? locations[index].id,
    );
    state = state.copyWith(locations: locations);
    await _persist();
    return true;
  }

  /// Replaces a destination identified by its stable identity.
  ///
  /// Unlike [editLocation] this works for legacy records without a
  /// `createdAt`, and cannot match the wrong record when timestamps collide.
  Future<bool> editLocationByStableId(
    String stableId,
    LocationModel updatedLocation,
  ) async {
    final index = state.locations.indexWhere(
      (location) => location.stableId == stableId,
    );
    if (index == -1) {
      log(
        'Attempted to edit location with unknown stableId: $stableId',
        tag: 'LocationNotifier',
      );
      return false;
    }
    final locations = [...state.locations];
    final existing = locations[index];
    locations[index] = updatedLocation.copyWith(
      createdAt: existing.createdAt,
      // Legacy records may not have an explicit id. Persist the matched
      // identity so renaming or moving the pin can never change it later.
      id: updatedLocation.id ?? existing.id ?? stableId,
    );
    state = state.copyWith(locations: locations);
    await _persist();
    return true;
  }

  /// Renames by stable identity, keeping the original creation time and id.
  Future<void> renameLocation(LocationModel location, String name) async {
    var index = state.locations.indexWhere(
      (item) => item.stableId == location.stableId,
    );
    if (index == -1) {
      index = state.locations.indexWhere((item) => identical(item, location));
    }
    if (index == -1) return;
    final locations = [...state.locations];
    locations[index] = locations[index].copyWith(name: name);
    state = state.copyWith(locations: locations);
    await _persist();
  }

  Future<void> removeLocation(int index) async {
    if (index < 0 || index >= state.locations.length) return;
    await _removeWhere(state.locations[index].stableId);
  }

  /// Removes a destination by stable identity. Selection state is adjusted so
  /// stale indices can never point at a different record afterwards.
  Future<void> removeByStableId(String stableId) async {
    await _removeWhere(stableId);
  }

  Future<void> _removeWhere(String stableId) async {
    final index = state.locations.indexWhere(
      (location) => location.stableId == stableId,
    );
    if (index < 0) return;

    final locations = [...state.locations]..removeAt(index);
    var selected = state.selectedIndex;
    if (selected == index) {
      selected = null;
    } else if (selected != null && selected > index) {
      selected = selected - 1;
    }
    state = LocationState(locations: locations, selectedIndex: selected);
    await _persist();
  }

  /// Replaces the entire collection (used by import and clear-data flows).
  Future<void> replaceAll(List<LocationModel> locations) async {
    state = LocationState(locations: List.of(locations));
    await _persist();
  }

  Future<void> clear() async {
    state = const LocationState();
    try {
      await _repository.clear();
    } catch (error, stackTrace) {
      ErrorHandler.reportAndNotify(
        error,
        stackTrace: stackTrace,
        tag: 'LocationNotifier',
      );
    }
  }

  void setSelectedLocation(int index) {
    if (index < 0 || index >= state.locations.length) return;
    state = state.copyWith(selectedIndex: index);
  }

  void clearSelection() {
    if (state.selectedIndex == null) return;
    state = state.copyWith(selectedIndex: null);
  }

  Future<void> _persist() async {
    try {
      await _repository.saveLocations(state.locations);
    } catch (error, stackTrace) {
      ErrorHandler.reportAndNotify(
        error,
        stackTrace: stackTrace,
        tag: 'LocationNotifier',
      );
    }
  }
}

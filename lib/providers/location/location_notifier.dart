import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/providers/location/location_repository.dart';
import 'package:wakepoint/providers/location/location_state.dart';
import 'package:wakepoint/utils/error_handler.dart';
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
    final withId = location.createdAt == null
        ? location.copyWith(createdAt: DateTime.now())
        : location;
    state = state.copyWith(locations: [...state.locations, withId]);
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
    locations[index] = updatedLocation.copyWith(createdAt: createdAt);
    state = state.copyWith(locations: locations);
    await _persist();
    return true;
  }

  Future<void> renameLocation(LocationModel location, String name) async {
    var index = location.createdAt == null
        ? -1
        : state.locations.indexWhere(
            (item) => item.createdAt == location.createdAt,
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

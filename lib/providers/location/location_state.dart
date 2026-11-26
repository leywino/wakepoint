import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:wakepoint/models/location_model.dart';

part 'location_state.freezed.dart';

@freezed
abstract class LocationState with _$LocationState {
  const LocationState._();

  const factory LocationState({
    @Default(<LocationModel>[]) List<LocationModel> locations,
    int? selectedIndex,
  }) = _LocationState;

  bool get hasSelection =>
      selectedIndex != null &&
      selectedIndex! >= 0 &&
      selectedIndex! < locations.length;

  LocationModel? get selectedLocation =>
      hasSelection ? locations[selectedIndex!] : null;
}

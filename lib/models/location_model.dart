import 'package:wakepoint/models/transport_mode.dart';
import 'package:wakepoint/utils/id_generator.dart';

/// A saved destination.
///
/// [id] is the stable identifier used by trips, deep links and diagnostics.
/// Older records did not have one, so [stableId] falls back to a deterministic
/// value derived from [createdAt]. Repositories assign a real UUID during
/// migration and persist it on the next save.
class LocationModel {
  String name;
  double latitude;
  double longitude;
  bool isEnabled;
  double radius;
  DateTime? createdAt;
  String? id;
  TransportMode transportMode;

  LocationModel({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.isEnabled,
    required this.radius,
    this.createdAt,
    this.id,
    this.transportMode = TransportMode.bus,
  });

  /// Stable identity for this destination. Never empty.
  String get stableId => (id != null && id!.isNotEmpty)
      ? id!
      : legacyIdFor(createdAt, name, latitude, longitude);

  Map<String, dynamic> toJson() => {
    'id': stableId,
    'name': name,
    'latitude': latitude,
    'longitude': longitude,
    'isEnabled': isEnabled,
    'radius': radius,
    'transportMode': transportMode.storageName,
    'createdAt': createdAt?.toIso8601String(),
  };

  factory LocationModel.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('Destination name is missing');
    }
    final latitude = (json['latitude'] as num?)?.toDouble();
    final longitude = (json['longitude'] as num?)?.toDouble();
    if (latitude == null || longitude == null) {
      throw const FormatException('Destination coordinates are missing');
    }
    final rawId = json['id'];
    final createdAt = DateTime.tryParse(json['createdAt']?.toString() ?? '');
    return LocationModel(
      id: rawId is String && rawId.isNotEmpty
          ? rawId
          : legacyIdFor(createdAt, name, latitude, longitude),
      name: name,
      latitude: latitude,
      longitude: longitude,
      isEnabled: json['isEnabled'] as bool? ?? true,
      radius: (json['radius'] as num?)?.toDouble() ?? 150.0,
      transportMode: TransportModeX.fromStorage(json['transportMode']),
      createdAt: createdAt,
    );
  }

  LocationModel copyWith({
    String? name,
    double? latitude,
    double? longitude,
    bool? isEnabled,
    double? radius,
    DateTime? createdAt,
    String? id,
    TransportMode? transportMode,
  }) {
    return LocationModel(
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isEnabled: isEnabled ?? this.isEnabled,
      radius: radius ?? this.radius,
      createdAt: createdAt ?? this.createdAt,
      id: id ?? this.id,
      transportMode: transportMode ?? this.transportMode,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LocationModel &&
        other.stableId == stableId &&
        other.name == name &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.isEnabled == isEnabled &&
        other.radius == radius &&
        other.transportMode == transportMode &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
    stableId,
    name,
    latitude,
    longitude,
    isEnabled,
    radius,
    transportMode,
    createdAt,
  );
}

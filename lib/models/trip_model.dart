import 'package:wakepoint/models/transport_mode.dart';

/// Final state of a recorded trip.
enum TripStatus { completed, cancelled, alarmTriggered }

extension TripStatusX on TripStatus {
  String get storageName => name;

  String get label {
    switch (this) {
      case TripStatus.completed:
        return 'Completed';
      case TripStatus.cancelled:
        return 'Cancelled';
      case TripStatus.alarmTriggered:
        return 'Alarm triggered';
    }
  }

  static TripStatus fromStorage(Object? value, {required bool alarmTriggered}) {
    if (value is TripStatus) return value;
    if (value is String) {
      for (final status in TripStatus.values) {
        if (status.name == value) return status;
      }
    }
    return alarmTriggered ? TripStatus.alarmTriggered : TripStatus.completed;
  }
}

/// A single breadcrumb. Route recording is opt-in; when no breadcrumbs exist
/// the UI must not invent a route or a distance.
class TripPoint {
  const TripPoint({
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    this.accuracyMeters,
  });

  final double latitude;
  final double longitude;
  final DateTime recordedAt;
  final double? accuracyMeters;

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'recordedAt': recordedAt.toIso8601String(),
    if (accuracyMeters != null) 'accuracy': accuracyMeters,
  };

  factory TripPoint.fromJson(Map<String, dynamic> json) {
    return TripPoint(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      recordedAt: DateTime.parse(json['recordedAt'] as String),
      accuracyMeters: (json['accuracy'] as num?)?.toDouble(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TripPoint &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.recordedAt == recordedAt &&
      other.accuracyMeters == accuracyMeters;

  @override
  int get hashCode =>
      Object.hash(latitude, longitude, recordedAt, accuracyMeters);
}

class TripModel {
  const TripModel({
    required this.id,
    required this.destinationName,
    required this.latitude,
    required this.longitude,
    required this.startedAt,
    this.endedAt,
    this.alarmTriggered = false,
    this.destinationId,
    this.status = TripStatus.completed,
    this.transportMode = TransportMode.bus,
    this.arrivalRadiusMeters = 150,
    this.distanceMeters,
    this.route = const [],
  });

  final String id;
  final String destinationName;
  final double latitude;
  final double longitude;
  final DateTime startedAt;
  final DateTime? endedAt;
  final bool alarmTriggered;

  /// Stable id of the saved destination, when it still exists.
  final String? destinationId;
  final TripStatus status;
  final TransportMode transportMode;
  final double arrivalRadiusMeters;

  /// Filled only when WakePoint has enough valid samples. `null` means the
  /// distance is not available, not zero.
  final double? distanceMeters;

  /// Breadcrumbs are empty unless route recording was explicitly enabled.
  final List<TripPoint> route;

  bool get isActive => endedAt == null;
  bool get hasRoute => route.length > 1;
  Duration? get duration => endedAt?.difference(startedAt);

  TripModel copyWith({
    String? id,
    String? destinationName,
    double? latitude,
    double? longitude,
    DateTime? startedAt,
    DateTime? endedAt,
    bool? alarmTriggered,
    String? destinationId,
    TripStatus? status,
    TransportMode? transportMode,
    double? arrivalRadiusMeters,
    double? distanceMeters,
    List<TripPoint>? route,
    bool clearEndedAt = false,
  }) {
    return TripModel(
      id: id ?? this.id,
      destinationName: destinationName ?? this.destinationName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      startedAt: startedAt ?? this.startedAt,
      endedAt: clearEndedAt ? null : (endedAt ?? this.endedAt),
      alarmTriggered: alarmTriggered ?? this.alarmTriggered,
      destinationId: destinationId ?? this.destinationId,
      status: status ?? this.status,
      transportMode: transportMode ?? this.transportMode,
      arrivalRadiusMeters: arrivalRadiusMeters ?? this.arrivalRadiusMeters,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      route: route ?? this.route,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'destinationId': destinationId,
    'destinationName': destinationName,
    'latitude': latitude,
    'longitude': longitude,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt?.toIso8601String(),
    'alarmTriggered': alarmTriggered,
    'status': status.storageName,
    'transportMode': transportMode.storageName,
    'arrivalRadiusMeters': arrivalRadiusMeters,
    if (distanceMeters != null) 'distanceMeters': distanceMeters,
    if (route.isNotEmpty)
      'route': route.map((point) => point.toJson()).toList(),
  };

  factory TripModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final destinationName = json['destinationName'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Trip id is missing');
    }
    if (destinationName is! String || destinationName.isEmpty) {
      throw const FormatException('Trip destination is missing');
    }
    final startedAt = DateTime.tryParse(json['startedAt']?.toString() ?? '');
    if (startedAt == null) {
      throw const FormatException('Trip start time is invalid');
    }
    final alarmTriggered = json['alarmTriggered'] as bool? ?? false;
    final rawRoute = json['route'];
    final route = rawRoute is List
        ? rawRoute
              .whereType<Map>()
              .map(
                (point) => TripPoint.fromJson(Map<String, dynamic>.from(point)),
              )
              .toList()
        : const <TripPoint>[];
    return TripModel(
      id: id,
      destinationId: json['destinationId'] as String?,
      destinationName: destinationName,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      startedAt: startedAt,
      endedAt: json['endedAt'] == null
          ? null
          : DateTime.tryParse(json['endedAt'].toString()),
      alarmTriggered: alarmTriggered,
      status: TripStatusX.fromStorage(
        json['status'],
        alarmTriggered: alarmTriggered,
      ),
      transportMode: TransportModeX.fromStorage(json['transportMode']),
      arrivalRadiusMeters:
          (json['arrivalRadiusMeters'] as num?)?.toDouble() ?? 150,
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble(),
      route: route,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TripModel &&
        other.id == id &&
        other.destinationId == destinationId &&
        other.destinationName == destinationName &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.startedAt == startedAt &&
        other.endedAt == endedAt &&
        other.alarmTriggered == alarmTriggered &&
        other.status == status &&
        other.transportMode == transportMode &&
        other.arrivalRadiusMeters == arrivalRadiusMeters &&
        other.distanceMeters == distanceMeters &&
        _routesEqual(other.route, route);
  }

  static bool _routesEqual(List<TripPoint> a, List<TripPoint> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    id,
    destinationId,
    destinationName,
    latitude,
    longitude,
    startedAt,
    endedAt,
    alarmTriggered,
    status,
    transportMode,
    arrivalRadiusMeters,
    distanceMeters,
    Object.hashAll(route),
  );
}

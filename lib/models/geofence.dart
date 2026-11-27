/// Platform-neutral geofence contracts shared by Android and iOS.
library;

enum GeofenceEventType { arrival, approach, error }

class GeofenceRegion {
  const GeofenceRegion({
    required this.tripId,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.arrivalRadiusMeters,
    this.approachRadiusMeters = 0,
  });

  final String tripId;
  final String name;
  final double latitude;
  final double longitude;
  final double arrivalRadiusMeters;
  final double approachRadiusMeters;

  bool get hasApproachRegion =>
      approachRadiusMeters > arrivalRadiusMeters &&
      approachRadiusMeters.isFinite;

  /// Returns a human-readable validation error, or null when the region is
  /// safe to hand to the platform.
  String? validate() {
    if (tripId.trim().isEmpty) return 'Trip id is required.';
    if (name.trim().isEmpty) return 'Destination name is required.';
    if (!latitude.isFinite || latitude < -90 || latitude > 90) {
      return 'Latitude must be between -90 and 90.';
    }
    if (!longitude.isFinite || longitude < -180 || longitude > 180) {
      return 'Longitude must be between -180 and 180.';
    }
    if (!arrivalRadiusMeters.isFinite || arrivalRadiusMeters <= 0) {
      return 'Arrival radius must be greater than zero.';
    }
    if (hasApproachRegion &&
        (!approachRadiusMeters.isFinite || approachRadiusMeters <= 0)) {
      return 'Approach radius must be greater than zero.';
    }
    return null;
  }
}

class GeofenceEvent {
  const GeofenceEvent({
    required this.type,
    this.tripId,
    this.destinationName,
    this.distanceMeters,
    this.message,
    required this.timestamp,
  });

  final GeofenceEventType type;
  final String? tripId;
  final String? destinationName;

  /// Only present when the native event genuinely provides a distance.
  final double? distanceMeters;
  final String? message;
  final DateTime timestamp;

  bool get isArrival => type == GeofenceEventType.arrival;
  bool get isApproach => type == GeofenceEventType.approach;
  bool get isError => type == GeofenceEventType.error;

  /// Validates a raw platform payload. Returns an error event instead of
  /// throwing so malformed native payloads never crash the tracking lifecycle.
  static GeofenceEvent? tryParse(Object? raw) {
    if (raw is! Map) {
      return GeofenceEvent(
        type: GeofenceEventType.error,
        message: 'Malformed geofence event payload.',
        timestamp: DateTime.now(),
      );
    }
    final map = Map<String, dynamic>.from(raw);
    final type = switch (map['type']?.toString()) {
      'arrival' => GeofenceEventType.arrival,
      'approach' => GeofenceEventType.approach,
      'error' => GeofenceEventType.error,
      _ => null,
    };
    if (type == null) {
      return GeofenceEvent(
        type: GeofenceEventType.error,
        message: 'Unknown geofence event type: ${map['type']}',
        timestamp: DateTime.now(),
      );
    }
    final rawTimestamp = map['timestamp'];
    final timestamp = switch (rawTimestamp) {
      int value => DateTime.fromMillisecondsSinceEpoch(value),
      num value => DateTime.fromMillisecondsSinceEpoch(value.toInt()),
      String value =>
        DateTime.tryParse(value) ??
            DateTime.fromMillisecondsSinceEpoch(int.tryParse(value) ?? 0),
      _ => DateTime.now(),
    };
    final rawDistance = map['distanceMeters'] ?? map['distance'];
    final distance = rawDistance is num && rawDistance.isFinite
        ? rawDistance.toDouble()
        : null;
    final tripId = map['tripId']?.toString();
    final name = map['name']?.toString() ?? map['destinationName']?.toString();
    return GeofenceEvent(
      type: type,
      tripId: (tripId == null || tripId.isEmpty) ? null : tripId,
      destinationName: (name == null || name.isEmpty) ? null : name,
      distanceMeters: distance,
      message: map['message']?.toString(),
      timestamp: timestamp,
    );
  }

  Map<String, dynamic> toMap() => {
    'type': type.name,
    if (tripId != null) 'tripId': tripId,
    if (destinationName != null) 'name': destinationName,
    if (distanceMeters != null) 'distanceMeters': distanceMeters,
    if (message != null) 'message': message,
    'timestamp': timestamp.millisecondsSinceEpoch,
  };
}

/// Capabilities surfaced to the UI so it never shows an Android-only control
/// on iOS (or vice versa).
class GeofenceCapability {
  const GeofenceCapability({
    required this.supported,
    required this.fullScreenIntentSupported,
    this.maxMonitoredRegions,
    this.minimumRadiusMeters,
  });

  const GeofenceCapability.unsupported()
    : supported = false,
      fullScreenIntentSupported = false,
      maxMonitoredRegions = 0,
      minimumRadiusMeters = null;

  final bool supported;
  final bool fullScreenIntentSupported;
  final int? maxMonitoredRegions;
  final double? minimumRadiusMeters;
}

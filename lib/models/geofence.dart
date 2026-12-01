/// Geofence contracts.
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

/// Platform geofence status. Separate from capabilities and Dart state for diagnostics.
class GeofenceStatus {
  const GeofenceStatus({
    required this.registered,
    this.tripId,
    this.destinationName,
    this.arrivalRadiusMeters,
    this.authorizationStatus,
    this.monitoredRegions,
    this.fullScreenIntentAllowed,
    this.notificationsEnabled,
    this.alarmChannelEnabled,
    this.alarmSoundEnabled,
    this.exactAlarmsAllowed,
    this.lastEventAt,
  });

  const GeofenceStatus.unsupported()
    : registered = false,
      tripId = null,
      destinationName = null,
      arrivalRadiusMeters = null,
      authorizationStatus = 'unsupported',
      monitoredRegions = 0,
      fullScreenIntentAllowed = false,
      notificationsEnabled = false,
      alarmChannelEnabled = false,
      alarmSoundEnabled = false,
      exactAlarmsAllowed = null,
      lastEventAt = null;

  final bool registered;
  final String? tripId;
  final String? destinationName;
  final double? arrivalRadiusMeters;

  /// Platform-native authorization description (Android grant state, iOS
  /// `CLAuthorizationStatus` name). Never a derived "looks fine" boolean.
  final String? authorizationStatus;
  final int? monitoredRegions;
  final bool? fullScreenIntentAllowed;
  final bool? notificationsEnabled;

  /// Android only. Whether the alarm channel is still enabled at high
  /// importance and whether the user has left its sound on. Channel settings
  /// are immutable after creation and remain user-controlled.
  final bool? alarmChannelEnabled;
  final bool? alarmSoundEnabled;

  /// Android only. `null` where the concept does not exist.
  final bool? exactAlarmsAllowed;
  final DateTime? lastEventAt;

  factory GeofenceStatus.fromMap(Map<String, dynamic> map) {
    final millis = (map['lastEventAt'] as num?)?.toInt();
    return GeofenceStatus(
      registered: map['registered'] as bool? ?? false,
      tripId: map['tripId'] as String?,
      destinationName: map['destinationName'] as String?,
      arrivalRadiusMeters: (map['arrivalRadiusMeters'] as num?)?.toDouble(),
      authorizationStatus: map['authorizationStatus'] as String?,
      monitoredRegions: (map['monitoredRegions'] as num?)?.toInt(),
      fullScreenIntentAllowed: map['fullScreenIntentAllowed'] as bool?,
      notificationsEnabled: map['notificationsEnabled'] as bool?,
      alarmChannelEnabled: map['alarmChannelEnabled'] as bool?,
      alarmSoundEnabled: map['alarmSoundEnabled'] as bool?,
      exactAlarmsAllowed: map['exactAlarmsAllowed'] as bool?,
      lastEventAt: millis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(millis),
    );
  }
}

/// UI capabilities. Prevents showing Android-only controls on iOS.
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

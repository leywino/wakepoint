class TripModel {
  const TripModel({
    required this.id,
    required this.destinationName,
    required this.latitude,
    required this.longitude,
    required this.startedAt,
    this.endedAt,
    this.alarmTriggered = false,
  });

  final String id;
  final String destinationName;
  final double latitude;
  final double longitude;
  final DateTime startedAt;
  final DateTime? endedAt;
  final bool alarmTriggered;

  TripModel copyWith({
    String? id,
    String? destinationName,
    double? latitude,
    double? longitude,
    DateTime? startedAt,
    DateTime? endedAt,
    bool? alarmTriggered,
  }) {
    return TripModel(
      id: id ?? this.id,
      destinationName: destinationName ?? this.destinationName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      alarmTriggered: alarmTriggered ?? this.alarmTriggered,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'destinationName': destinationName,
    'latitude': latitude,
    'longitude': longitude,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt?.toIso8601String(),
    'alarmTriggered': alarmTriggered,
  };

  factory TripModel.fromJson(Map<String, dynamic> json) => TripModel(
    id: json['id'] as String,
    destinationName: json['destinationName'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    startedAt: DateTime.parse(json['startedAt'] as String),
    endedAt: json['endedAt'] == null
        ? null
        : DateTime.tryParse(json['endedAt'] as String),
    alarmTriggered: json['alarmTriggered'] as bool? ?? false,
  );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TripModel &&
        other.id == id &&
        other.destinationName == destinationName &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.startedAt == startedAt &&
        other.endedAt == endedAt &&
        other.alarmTriggered == alarmTriggered;
  }

  @override
  int get hashCode => Object.hash(
    id,
    destinationName,
    latitude,
    longitude,
    startedAt,
    endedAt,
    alarmTriggered,
  );
}

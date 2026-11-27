/// How the user is travelling to a destination.
///
/// The suggested radius is only a starting point; the user can always override
/// it with the radius control. Keep this mapping in one place so the UI, the
/// trip model and exports agree.
enum TransportMode { walking, bus, train, car, bicycle }

extension TransportModeX on TransportMode {
  /// Stable value written to storage and exports. Do not rename casually.
  String get storageName => name;

  String get label {
    switch (this) {
      case TransportMode.walking:
        return 'Walking';
      case TransportMode.bus:
        return 'Bus';
      case TransportMode.train:
        return 'Train';
      case TransportMode.car:
        return 'Car';
      case TransportMode.bicycle:
        return 'Bicycle';
    }
  }

  /// Starting radius in metres. These are suggestions, not universal truths.
  double get suggestedRadiusMeters {
    switch (this) {
      case TransportMode.walking:
        return 50;
      case TransportMode.bus:
        return 150;
      case TransportMode.train:
        return 200;
      case TransportMode.car:
        return 100;
      case TransportMode.bicycle:
        return 75;
    }
  }

  static TransportMode fromStorage(Object? value, {TransportMode? fallback}) {
    if (value is TransportMode) return value;
    if (value is String) {
      for (final mode in TransportMode.values) {
        if (mode.name == value) return mode;
      }
    }
    // Existing destinations were created before transport modes existed.
    // They used a 150 m radius, which matches the bus suggestion.
    return fallback ?? TransportMode.bus;
  }
}

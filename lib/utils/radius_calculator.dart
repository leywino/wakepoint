import 'package:wakepoint/models/transport_mode.dart';

/// Platform minimum radius for reliable geofence transitions.
const double kMinimumArrivalRadiusMeters = 100;

/// Manual radius control limits.
const double kMinimumSelectableRadiusMeters = 100;
const double kMaximumSelectableRadiusMeters = 5000;

/// Returns platform-registered radius (clamped to minimum).
double effectiveArrivalRadius(double configuredRadiusMeters) {
  if (configuredRadiusMeters.isNaN || configuredRadiusMeters <= 0) {
    return kMinimumArrivalRadiusMeters;
  }
  return configuredRadiusMeters < kMinimumArrivalRadiusMeters
      ? kMinimumArrivalRadiusMeters
      : configuredRadiusMeters;
}

/// Transport mode suggestion, clamped to platform minimum. Raw value available.
double suggestedEffectiveRadius(TransportMode mode) =>
    effectiveArrivalRadius(mode.suggestedRadiusMeters);

/// Returns true if radius was clamped to minimum.
bool suggestionWasClamped(TransportMode mode) =>
    mode.suggestedRadiusMeters < kMinimumArrivalRadiusMeters;

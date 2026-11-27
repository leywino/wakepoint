import 'package:wakepoint/models/transport_mode.dart';

/// The platform geofencing implementations are unreliable below this radius
/// (Android's Play Services geofencing and Core Location both need a larger
/// area to detect transitions safely). Suggested values below this are still
/// shown to the user, but the effective monitored radius is clamped.
const double kMinimumArrivalRadiusMeters = 100;

/// Radius values shown by the manual radius control.
const double kMinimumSelectableRadiusMeters = 100;
const double kMaximumSelectableRadiusMeters = 5000;

/// Returns the radius that should actually be registered with the platform.
double effectiveArrivalRadius(double configuredRadiusMeters) {
  if (configuredRadiusMeters.isNaN || configuredRadiusMeters <= 0) {
    return kMinimumArrivalRadiusMeters;
  }
  return configuredRadiusMeters < kMinimumArrivalRadiusMeters
      ? kMinimumArrivalRadiusMeters
      : configuredRadiusMeters;
}

/// Suggested radius for a transport mode, clamped to the platform minimum for
/// display and registration purposes. The raw suggestion remains available on
/// [TransportMode.suggestedRadiusMeters] for documentation and exports.
double suggestedEffectiveRadius(TransportMode mode) =>
    effectiveArrivalRadius(mode.suggestedRadiusMeters);

/// Whether a suggestion had to be raised to the platform minimum.
bool suggestionWasClamped(TransportMode mode) =>
    mode.suggestedRadiusMeters < kMinimumArrivalRadiusMeters;

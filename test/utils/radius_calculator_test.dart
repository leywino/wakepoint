import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/models/transport_mode.dart';
import 'package:wakepoint/utils/radius_calculator.dart';

void main() {
  test('clamps invalid and too-small radii to the platform minimum', () {
    expect(effectiveArrivalRadius(double.nan), kMinimumArrivalRadiusMeters);
    expect(effectiveArrivalRadius(-5), kMinimumArrivalRadiusMeters);
    expect(effectiveArrivalRadius(0), kMinimumArrivalRadiusMeters);
    expect(effectiveArrivalRadius(50), kMinimumArrivalRadiusMeters);
    expect(effectiveArrivalRadius(1000), 1000);
  });

  test('suggested radii are clamped for display and registration', () {
    expect(
      suggestedEffectiveRadius(TransportMode.walking),
      kMinimumArrivalRadiusMeters,
    );
    expect(suggestionWasClamped(TransportMode.walking), isTrue);
    expect(
      suggestedEffectiveRadius(TransportMode.bus),
      TransportMode.bus.suggestedRadiusMeters,
    );
    expect(suggestionWasClamped(TransportMode.bus), isFalse);
  });
}

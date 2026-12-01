library;

export 'constant_assets.dart';
export 'constant_sizes.dart';
export 'constant_strings.dart';

/// Version sync with pubspec.yaml
const String kAppVersion = '0.7.1';

/// Upper bound for a single foreground location fix. Shared by the trip start
/// preflight and the home screen so neither can spin forever on a hostile GPS.
const Duration kLocationFixTimeout = Duration(seconds: 25);

const String kDefaultFont = 'Poppins';
const String googlePlacesApiKey = String.fromEnvironment(
  'GOOGLE_PLACES_API_KEY',
);
const List<int> ksRadiusOptions = [
  100,
  150,
  200,
  250,
  300,
  350,
  400,
  450,
  500,
  550,
  600,
  650,
  700,
  750,
  800,
  850,
  900,
  950,
  1000,
  1100,
  1200,
  1300,
  1400,
  1500,
  1600,
  1700,
  1800,
  1900,
  2000,
  2100,
  2200,
  2300,
  2400,
  2500,
  2750,
  3000,
  3500,
  4000,
  4500,
  5000,
];

const List<double> kcDistanceNumberList = [5.0, 7.5, 10.0, 12.5, 15.0];

const int alarmDurationDismissed = 0;
const int alarmDuration15s = 15;
const int alarmDuration30s = 30;
const int alarmDuration60s = 60;
const int alarmDuration90s = 90;

const List<int> alarmDurationOptions = [
  alarmDurationDismissed,
  alarmDuration15s,
  alarmDuration30s,
  alarmDuration60s,
  alarmDuration90s,
];

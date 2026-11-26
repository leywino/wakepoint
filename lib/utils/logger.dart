import 'dart:developer' as dev;

final Map<String, bool> kFeatureLogs = {
  'AutoCompleteTextField': true,
  'AddLocationScreen': true,
  'PlacesService': true,
  'MapWidget': true,
  'General': true,
  'SettingsRepository': true,
  'SettingsNotifier': true,
  'LocationRepository': true,
  'LocationNotifier': true,
  'TrackingNotifier': true,
  'TripRepository': true,
  'TripNotifier': true,
  'PermissionNotifier': true,
  'NotificationService': true,
  'AlarmService': true,
  'HomeScreen': true,
  'Error': true,
};

void log(String message, {String tag = 'General'}) {
  if (kFeatureLogs[tag] == true) {
    dev.log('[$tag] $message');
  }
}

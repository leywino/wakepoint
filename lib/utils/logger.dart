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
  'AlarmNotifier': true,
  'HomeScreen': true,
  'DeepLink': true,
  'Widget': true,
  'LiveActivity': true,
  'DataTransfer': true,
  'Error': true,
};

const int _maxRememberedLogs = 250;
final List<String> _recentLogs = [];

/// Recent in-memory log lines for the diagnostics screen. Never contains
/// secrets because callers pass only status messages/errors.
List<String> get recentLogs => List.unmodifiable(_recentLogs);

void clearRecentLogs() => _recentLogs.clear();

void log(String message, {String tag = 'General'}) {
  if (kFeatureLogs[tag] == true) {
    final line = '[${DateTime.now().toIso8601String()}] [$tag] $message';
    _recentLogs.add(line);
    if (_recentLogs.length > _maxRememberedLogs) {
      _recentLogs.removeAt(0);
    }
    dev.log(line);
  }
}

import 'dart:async';
import 'dart:developer' as dev;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Feature gates for the lightweight in-app logger. Debug output is always
/// available through the diagnostics screen; the gates only silence dev.log
/// noise from noisy subsystems.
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
  'Startup': true,
  'Navigation': true,
  'MapPlatform': true,
};

const int _maxRememberedLogs = 400;
const String _storageKey = 'diagnostic_log_v1';
const String _reportFileName = 'wakepoint-diagnostics.txt';

final List<String> _recentLogs = [];
SharedPreferences? _prefs;
Timer? _flushTimer;
bool _hooksInstalled = false;

/// Recent log lines, oldest first. Includes entries restored from the previous
/// run so a crash can be investigated after relaunching the app.
List<String> get recentLogs => List.unmodifiable(_recentLogs);

/// Loads persisted diagnostics and installs global Flutter/Dart error hooks.
///
/// Safe to call more than once. Storage failures never escape: diagnostics
/// must not be able to take the application down with them.
Future<void> initializeDiagnostics(SharedPreferences prefs) async {
  _prefs = prefs;
  try {
    final stored = prefs.getStringList(_storageKey);
    if (stored != null && stored.isNotEmpty && _recentLogs.isEmpty) {
      _recentLogs.addAll(stored);
      _trim();
    }
  } catch (error) {
    dev.log('Could not restore diagnostics: $error');
  }
  _installErrorHooks();
  log('Application started', tag: 'Startup');
}

void _installErrorHooks() {
  if (_hooksInstalled) return;
  _hooksInstalled = true;

  FlutterError.onError = (details) {
    log(
      'Flutter error: ${details.exceptionAsString()}\n'
      '${details.stack ?? StackTrace.empty}',
      tag: 'Error',
    );
    FlutterError.presentError(details);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    log('Uncaught platform error: $error\n$stack', tag: 'Error');
    return true;
  };
}

/// Redacts credentials and precise coordinates before a line is stored or
/// shown in the diagnostics screen.
String redactDiagnosticText(String input) {
  var output = input;
  output = output.replaceAll(
    RegExp(r'AIza[0-9A-Za-z_-]{20,}'),
    '[redacted-key]',
  );
  output = output.replaceAllMapped(
    RegExp(
      r'\b(api[_-]?key|key|token|secret|password)\b\s*[=:]\s*[^\s,;]+',
      caseSensitive: false,
    ),
    (match) => '${match.group(1)}=[redacted]',
  );
  output = output.replaceAllMapped(
    RegExp(
      r'\b(latitude|longitude|lat|lng|lon)\b\s*[:=]\s*-?\d+(?:\.\d+)?',
      caseSensitive: false,
    ),
    (match) => '${match.group(1)}=[redacted]',
  );
  output = output.replaceAll(
    RegExp(r'-?\d{1,3}\.\d{3,}\s*,\s*-?\d{1,3}\.\d{3,}'),
    '[coordinates]',
  );
  return output;
}

void log(String message, {String tag = 'General'}) {
  final safe = redactDiagnosticText(message);
  final line = '[${DateTime.now().toIso8601String()}] [$tag] $safe';
  _recentLogs.add(line);
  _trim();
  if (kFeatureLogs[tag] == true) {
    dev.log(line);
  }
  _scheduleFlush();
}

void logError(
  Object error,
  StackTrace? stackTrace, {
  String tag = 'Error',
  String? context,
}) {
  final prefix = context == null ? '' : '$context: ';
  log('$prefix$error\n${stackTrace ?? StackTrace.empty}', tag: tag);
}

void clearRecentLogs() {
  _recentLogs.clear();
  _flushTimer?.cancel();
  try {
    _prefs?.remove(_storageKey);
  } catch (error) {
    dev.log('Could not clear diagnostics: $error');
  }
}

/// Writes buffered lines immediately. Used before exporting and by tests.
Future<void> flushDiagnostics() async {
  _flushTimer?.cancel();
  try {
    await _prefs?.setStringList(_storageKey, List.of(_recentLogs));
  } catch (error) {
    dev.log('Could not persist diagnostics: $error');
  }
}

/// Full text report suitable for sharing from the diagnostics screen.
String buildDiagnosticReport() => _recentLogs.join('\n');

/// Writes the report to a temporary file for the system share sheet.
Future<File> createDiagnosticReportFile() async {
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/$_reportFileName');
  await file.writeAsString(buildDiagnosticReport());
  return file;
}

void _trim() {
  if (_recentLogs.length > _maxRememberedLogs) {
    _recentLogs.removeRange(0, _recentLogs.length - _maxRememberedLogs);
  }
}

void _scheduleFlush() {
  if (_prefs == null) return;
  // Batch writes: an error storm must not turn into synchronous disk work on
  // the UI thread.
  _flushTimer?.cancel();
  _flushTimer = Timer(const Duration(seconds: 2), () {
    try {
      _prefs?.setStringList(_storageKey, List.of(_recentLogs));
    } catch (error) {
      dev.log('Could not persist diagnostics: $error');
    }
  });
}

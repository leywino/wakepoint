import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakepoint/utils/logger.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    _clearForTest();
    final prefs = await SharedPreferences.getInstance();
    await initializeDiagnostics(prefs);
    _clearForTest();
  });

  test('redacts API keys, credentials and precise coordinates', () {
    const input =
        'key=AIzaSyD-1234567890abcdefghijklmnop lat: 52.520008, '
        'longitude=13.404954 password=hunter2';
    final output = redactDiagnosticText(input);
    expect(output, isNot(contains('AIzaSy')));
    expect(output, isNot(contains('52.520008')));
    expect(output, isNot(contains('13.404954')));
    expect(output, isNot(contains('hunter2')));
    expect(output, contains('[redacted]'));
  });

  test('caps the in-memory log and persists a flushed report', () async {
    for (var i = 0; i < 420; i++) {
      log('entry $i');
    }
    expect(recentLogs.length, lessThanOrEqualTo(400));
    expect(recentLogs.last, contains('entry 419'));

    await flushDiagnostics();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('diagnostic_log_v1'), isNotNull);
    expect(buildDiagnosticReport(), contains('entry 419'));
  });

  test('logs errors with a context label without throwing', () {
    logError(
      Exception('platform channel failed'),
      StackTrace.current,
      context: 'Add Location',
    );
    expect(recentLogs.last, contains('[Error]'));
    expect(recentLogs.last, contains('Add Location'));
  });
}

void _clearForTest() => clearRecentLogs();

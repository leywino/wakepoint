import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakepoint/services/alarm_service.dart';
import 'package:wakepoint/services/location_service.dart';

part 'app_providers.g.dart';

/// Bound once in `main()` and overridden in tests with a fake instance.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope',
  );
});

@Riverpod(keepAlive: true)
LocationService locationService(Ref ref) => LocationService();

@Riverpod(keepAlive: true)
AlarmService alarmService(Ref ref) => AlarmService();

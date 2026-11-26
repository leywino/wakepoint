import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/utils/exceptions.dart';
import 'package:wakepoint/utils/logger.dart';

part 'trip_repository.g.dart';

const String _tripHistoryKey = 'trip_history';

abstract class TripRepository {
  List<TripModel> loadHistory();

  Future<void> saveHistory(List<TripModel> trips);
}

class SharedPreferencesTripRepository implements TripRepository {
  SharedPreferencesTripRepository(this._prefs);

  final SharedPreferences _prefs;

  @override
  List<TripModel> loadHistory() {
    try {
      final saved = _prefs.getString(_tripHistoryKey);
      if (saved == null) return [];
      return (jsonDecode(saved) as List)
          .map((e) => TripModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (error, stackTrace) {
      log('Unable to read trip history: $error', tag: 'TripRepository');
      log(stackTrace.toString(), tag: 'TripRepository');
      return [];
    }
  }

  @override
  Future<void> saveHistory(List<TripModel> trips) async {
    try {
      final encoded = jsonEncode(trips.map((e) => e.toJson()).toList());
      await _prefs.setString(_tripHistoryKey, encoded);
    } catch (error, stackTrace) {
      throw StorageException(
        'Unable to save trip history',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }
}

@Riverpod(keepAlive: true)
TripRepository tripRepository(Ref ref) {
  return SharedPreferencesTripRepository(ref.watch(sharedPreferencesProvider));
}

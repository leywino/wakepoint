import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakepoint/services/storage_keys.dart';
import 'package:wakepoint/utils/logger.dart';

/// Version of the whole on-device store (as opposed to the version of an
/// individual document, which lives inside the stored JSON).
///
/// 0 = pre-versioning install
/// 1 = versioned envelopes for destinations and trips
/// 2 = envelopes plus a validated active-trip document
const int kAppStorageSchemaVersion = 2;

const String kStorageSchemaVersionKey = 'wakepoint_storage_schema_version';
const String kStorageMigrationBackupKey = 'wakepoint_storage_backup';
const String kStorageMigrationBackupVersionKey =
    'wakepoint_storage_backup_version';
const String kStorageMigrationErrorKey = 'wakepoint_storage_migration_error';

/// Result of a migration attempt, surfaced in diagnostics.
class StorageMigrationResult {
  const StorageMigrationResult({
    required this.fromVersion,
    required this.toVersion,
    this.notes = const [],
    this.error,
  });

  final int fromVersion;
  final int toVersion;
  final List<String> notes;
  final String? error;

  bool get ok => error == null;
  bool get changed => fromVersion != toVersion;
}

/// Upgrades the persisted store to [kAppStorageSchemaVersion].
///
/// Guarantees:
/// - The raw values of every user-data key are copied to
///   [kStorageMigrationBackupKey] before anything is rewritten.
/// - Every step is idempotent, so a crash between steps is safe to retry.
/// - Unparseable values are left untouched (reading code already tolerates
///   them) instead of being deleted.
/// - A storage failure is recorded and never throws into app startup.
class StorageMigrator {
  StorageMigrator(this._prefs);

  final SharedPreferences _prefs;

  static const List<String> _userDataKeys = [
    kSavedLocationsKey,
    kActiveLocationTripKey,
    kTripHistoryKey,
    kActiveTripKey,
  ];

  Future<StorageMigrationResult> migrate() async {
    final from = _prefs.getInt(kStorageSchemaVersionKey) ?? 0;
    if (from >= kAppStorageSchemaVersion) {
      return StorageMigrationResult(fromVersion: from, toVersion: from);
    }

    final notes = <String>[];
    try {
      await _writeBackup(from);
    } catch (error, stackTrace) {
      // Never rewrite user data if the safety copy could not be written.
      log('Refusing to migrate without a backup: $error', tag: 'Startup');
      await _recordError(error, stackTrace);
      return StorageMigrationResult(
        fromVersion: from,
        toVersion: from,
        error: 'Could not write the pre-migration backup: $error',
      );
    }

    try {
      final wrappedLocations = await _wrapLegacyList(
        key: kSavedLocationsKey,
        collectionName: 'locations',
        schemaVersion: 2,
        notes: notes,
      );
      final wrappedTrips = await _wrapLegacyList(
        key: kTripHistoryKey,
        collectionName: 'trips',
        schemaVersion: 2,
        notes: notes,
      );
      final activeTrip = _validateActiveTrip(notes);

      if (wrappedLocations || wrappedTrips || activeTrip) {
        notes.add(
          'Upgraded persisted documents to schema $kAppStorageSchemaVersion.',
        );
      }
      await _prefs.setInt(kStorageSchemaVersionKey, kAppStorageSchemaVersion);
      await _prefs.remove(kStorageMigrationErrorKey);
      return StorageMigrationResult(
        fromVersion: from,
        toVersion: kAppStorageSchemaVersion,
        notes: notes,
      );
    } catch (error, stackTrace) {
      await _recordError(error, stackTrace);
      return StorageMigrationResult(
        fromVersion: from,
        toVersion: from,
        notes: notes,
        error: '$error',
      );
    }
  }

  Future<void> _writeBackup(int fromVersion) async {
    final values = <String, Object?>{};
    for (final key in _userDataKeys) {
      values[key] = _prefs.get(key);
    }
    final payload = jsonEncode({
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'fromVersion': fromVersion,
      'values': values,
    });
    await _prefs.setString(kStorageMigrationBackupKey, payload);
    await _prefs.setInt(kStorageMigrationBackupVersionKey, fromVersion);
  }

  /// Wraps a legacy bare JSON list in a versioned envelope. Returns true when
  /// the value was actually changed.
  Future<bool> _wrapLegacyList({
    required String key,
    required String collectionName,
    required int schemaVersion,
    required List<String> notes,
  }) async {
    final raw = _prefs.getString(key);
    if (raw == null) return false;

    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      notes.add('$collectionName data is not valid JSON; left untouched.');
      return false;
    }

    if (decoded is Map) {
      // Already an envelope. Older envelopes are forward-compatible because
      // readers tolerate missing fields per record.
      return false;
    }
    if (decoded is! List) {
      notes.add(
        '$collectionName data has an unexpected shape; left untouched.',
      );
      return false;
    }

    await _prefs.setString(
      key,
      jsonEncode({'schemaVersion': schemaVersion, collectionName: decoded}),
    );
    return true;
  }

  /// The active trip is a single object. A legacy install could have written a
  /// list or a truncated value; those are left for the repository's tolerant
  /// reader rather than deleted here.
  bool _validateActiveTrip(List<String> notes) {
    final raw = _prefs.getString(kActiveTripKey);
    if (raw == null) return false;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return false;
      notes.add('Active trip data has an unexpected shape; left untouched.');
    } on FormatException {
      notes.add('Active trip data is not valid JSON; left untouched.');
    }
    return false;
  }

  Future<void> _recordError(Object error, StackTrace stackTrace) async {
    log('Storage migration failed: $error\n$stackTrace', tag: 'Startup');
    try {
      await _prefs.setString(kStorageMigrationErrorKey, '$error');
    } catch (_) {
      // Diagnostics must never break startup.
    }
  }
}

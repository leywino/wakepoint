import 'dart:convert';

import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/utils/exceptions.dart';

/// Version of the portable WakePoint backup document.
///
/// This is intentionally independent from the internal SharedPreferences
/// schema: backups are user-facing and must be stable.
const int kWakePointExportSchemaVersion = 1;

/// Refuse absurdly large backups before decoding them.
///
/// Import decodes the whole file into memory, so an attacker-supplied or
/// accidentally huge file should fail fast with a clear message instead of
/// exhausting memory.
const int kMaxImportCharacters = 20 * 1024 * 1024;

/// Same limit expressed in bytes, for callers that read the file first.
const int kMaxImportBytes = kMaxImportCharacters;

class WakePointExport {
  const WakePointExport({
    required this.exportedAt,
    required this.locations,
    required this.trips,
  });

  final DateTime exportedAt;
  final List<LocationModel> locations;
  final List<TripModel> trips;

  Map<String, dynamic> toJson({bool includeRoutes = true}) => {
    'app': 'wakepoint',
    'schemaVersion': kWakePointExportSchemaVersion,
    'exportedAt': exportedAt.toUtc().toIso8601String(),
    'locations': locations.map((location) => location.toJson()).toList(),
    'trips': trips
        .map(
          (trip) => includeRoutes || trip.route.isEmpty
              ? trip.toJson()
              : _withoutRoute(trip),
        )
        .toList(),
  };
}

Map<String, dynamic> _withoutRoute(TripModel trip) {
  final json = trip.toJson();
  json.remove('route');
  return json;
}

class ParsedImport {
  const ParsedImport({
    required this.schemaVersion,
    required this.exportedAt,
    required this.locations,
    required this.trips,
    this.warnings = const [],
  });

  final int schemaVersion;
  final DateTime? exportedAt;
  final List<LocationModel> locations;
  final List<TripModel> trips;
  final List<String> warnings;
}

class ImportSummary {
  const ImportSummary({
    this.locationsAdded = 0,
    this.locationsSkipped = 0,
    this.tripsAdded = 0,
    this.tripsSkipped = 0,
    this.warnings = const [],
  });

  final int locationsAdded;
  final int locationsSkipped;
  final int tripsAdded;
  final int tripsSkipped;
  final List<String> warnings;

  int get totalAdded => locationsAdded + tripsAdded;
  int get totalSkipped => locationsSkipped + tripsSkipped;

  String get message =>
      'Added $locationsAdded destination(s) and $tripsAdded trip(s); '
      'skipped $totalSkipped duplicate(s).';
}

class ImportMergeResult {
  const ImportMergeResult({
    required this.locations,
    required this.trips,
    required this.summary,
  });

  final List<LocationModel> locations;
  final List<TripModel> trips;
  final ImportSummary summary;
}

class DataTransferService {
  const DataTransferService();

  String exportToJson({
    required List<LocationModel> locations,
    required List<TripModel> trips,
    bool includeRoutes = true,
    DateTime? exportedAt,
  }) {
    final export = WakePointExport(
      exportedAt: exportedAt ?? DateTime.now(),
      locations: locations,
      trips: trips,
    );
    return const JsonEncoder.withIndent('  ')
        .convert(export.toJson(includeRoutes: includeRoutes));
  }

  ParsedImport parseImport(String source) {
    if (source.length > kMaxImportCharacters) {
      throw const DataTransferException(
        'This backup is too large to import.',
        details: ['The file is larger than 20 MB. Select a smaller backup.'],
      );
    }
    Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (error) {
      throw DataTransferException(
        'This file is not valid JSON.',
        details: [error.message],
      );
    }
    if (decoded is! Map) {
      throw const DataTransferException(
        'The selected file is not a WakePoint backup.',
      );
    }
    final map = Map<String, dynamic>.from(decoded);
    final version = map['schemaVersion'];
    if (version is! int) {
      throw const DataTransferException(
        'The backup does not contain a schema version.',
      );
    }
    if (version > kWakePointExportSchemaVersion) {
      throw DataTransferException(
        'This backup was created by a newer WakePoint version.',
        details: [
          'Backup schema $version, supported up to '
              '$kWakePointExportSchemaVersion.',
        ],
      );
    }
    if (version < 1) {
      throw DataTransferException('Unsupported backup schema: $version.');
    }

    final rawLocations = map['locations'];
    final rawTrips = map['trips'];
    if (rawLocations is! List || rawTrips is! List) {
      throw const DataTransferException(
        'The backup is missing its locations or trips list.',
      );
    }

    final warnings = <String>[];
    final locations = <LocationModel>[];
    final locationIds = <String>{};
    for (var i = 0; i < rawLocations.length; i++) {
      final raw = rawLocations[i];
      if (raw is! Map) {
        warnings.add('Location #${i + 1} is not an object and was ignored.');
        continue;
      }
      final LocationModel location;
      try {
        location = LocationModel.fromJson(Map<String, dynamic>.from(raw));
      } catch (error) {
        warnings.add('Location #${i + 1} is invalid: $error');
        continue;
      }
      final validation = _validateLocation(location);
      if (validation != null) {
        warnings.add('Location #${i + 1}: $validation');
        continue;
      }
      if (!locationIds.add(location.stableId)) {
        warnings.add(
          'Location "${location.name}" appears more than once and was skipped.',
        );
        continue;
      }
      locations.add(location);
    }

    final trips = <TripModel>[];
    final tripIds = <String>{};
    for (var i = 0; i < rawTrips.length; i++) {
      final raw = rawTrips[i];
      if (raw is! Map) {
        warnings.add('Trip #${i + 1} is not an object and was ignored.');
        continue;
      }
      final TripModel trip;
      try {
        trip = TripModel.fromJson(Map<String, dynamic>.from(raw));
      } catch (error) {
        warnings.add('Trip #${i + 1} is invalid: $error');
        continue;
      }
      final validation = _validateTrip(trip);
      if (validation != null) {
        warnings.add('Trip #${i + 1}: $validation');
        continue;
      }
      if (!tripIds.add(trip.id)) {
        warnings.add('Trip ${trip.id} appears more than once and was skipped.');
        continue;
      }
      trips.add(trip);
    }

    if (locations.isEmpty && trips.isEmpty && warnings.isNotEmpty) {
      throw DataTransferException(
        'No valid records could be imported.',
        details: warnings,
      );
    }

    return ParsedImport(
      schemaVersion: version,
      exportedAt: DateTime.tryParse(map['exportedAt']?.toString() ?? ''),
      locations: locations,
      trips: trips,
      warnings: warnings,
    );
  }

  /// Validates the entire document before returning a merged result. No data
  /// is written by this method; callers persist the result only after success.
  ImportMergeResult merge({
    required List<LocationModel> existingLocations,
    required List<TripModel> existingTrips,
    required ParsedImport imported,
  }) {
    final locationIds = existingLocations.map((l) => l.stableId).toSet();
    final tripIds = existingTrips.map((t) => t.id).toSet();
    var locationsAdded = 0;
    var locationsSkipped = 0;
    final mergedLocations = [...existingLocations];
    for (final location in imported.locations) {
      if (locationIds.add(location.stableId)) {
        mergedLocations.add(location);
        locationsAdded++;
      } else {
        locationsSkipped++;
      }
    }

    var tripsAdded = 0;
    var tripsSkipped = 0;
    final mergedTrips = [...existingTrips];
    for (final trip in imported.trips) {
      if (tripIds.add(trip.id)) {
        mergedTrips.add(trip);
        tripsAdded++;
      } else {
        tripsSkipped++;
      }
    }
    mergedTrips.sort((a, b) => b.startedAt.compareTo(a.startedAt));

    return ImportMergeResult(
      locations: mergedLocations,
      trips: mergedTrips,
      summary: ImportSummary(
        locationsAdded: locationsAdded,
        locationsSkipped: locationsSkipped,
        tripsAdded: tripsAdded,
        tripsSkipped: tripsSkipped,
        warnings: imported.warnings,
      ),
    );
  }

  /// GPX 1.1 export. Returns null when no trip has an actual breadcrumb route,
  /// so the app never hands the user an empty or misleading file.
  String? exportGpx(List<TripModel> trips) {
    final withRoutes = trips.where((trip) => trip.hasRoute).toList();
    if (withRoutes.isEmpty) return null;
    final buffer = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln(
        '<gpx version="1.1" creator="WakePoint" '
        'xmlns="http://www.topografix.com/GPX/1/1">',
      );
    for (final trip in withRoutes) {
      buffer
        ..writeln('  <trk>')
        ..writeln('    <name>${_xmlEscape(trip.destinationName)}</name>')
        ..writeln('    <trkseg>');
      for (final point in trip.route) {
        buffer.writeln(
          '      <trkpt lat="${point.latitude}" lon="${point.longitude}">'
          '<time>${point.recordedAt.toUtc().toIso8601String()}</time>'
          '</trkpt>',
        );
      }
      buffer
        ..writeln('    </trkseg>')
        ..writeln('  </trk>');
    }
    buffer.writeln('</gpx>');
    return buffer.toString();
  }

  String? _validateLocation(LocationModel location) {
    if (location.name.trim().isEmpty) return 'name is missing.';
    if (!location.latitude.isFinite ||
        location.latitude < -90 ||
        location.latitude > 90) {
      return 'latitude is out of range.';
    }
    if (!location.longitude.isFinite ||
        location.longitude < -180 ||
        location.longitude > 180) {
      return 'longitude is out of range.';
    }
    if (!location.radius.isFinite || location.radius <= 0) {
      return 'radius must be greater than zero.';
    }
    return null;
  }

  String? _validateTrip(TripModel trip) {
    if (trip.destinationName.trim().isEmpty) return 'destination is missing.';
    if (!trip.latitude.isFinite || trip.latitude < -90 || trip.latitude > 90) {
      return 'latitude is out of range.';
    }
    if (!trip.longitude.isFinite ||
        trip.longitude < -180 ||
        trip.longitude > 180) {
      return 'longitude is out of range.';
    }
    if (trip.endedAt != null && trip.endedAt!.isBefore(trip.startedAt)) {
      return 'end time is before the start time.';
    }
    if (trip.distanceMeters != null &&
        (!trip.distanceMeters!.isFinite || trip.distanceMeters! < 0)) {
      return 'distance is invalid.';
    }
    return null;
  }

  String _xmlEscape(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');
}

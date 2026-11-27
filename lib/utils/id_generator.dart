import 'dart:math';

final Random _random = Random.secure();

/// Returns an RFC 4122 version 4 UUID. Used for stable destination and trip
/// identifiers so persistence, deep links and widget/Live Activity state all
/// refer to the same record.
String generateId() {
  final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20)}';
}

/// Deterministic identifier for records created before UUIDs were introduced.
/// The value is stable across launches, which is what restoration needs. The
/// name and coordinates are always included so two destinations created in the
/// same instant cannot collide.
String legacyIdFor(
  DateTime? createdAt,
  String name,
  double latitude,
  double longitude,
) {
  final timestamp = createdAt?.toIso8601String() ?? 'unknown';
  return 'legacy-$timestamp-${name.trim()}-$latitude-$longitude';
}

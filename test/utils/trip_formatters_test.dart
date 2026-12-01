import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/utils/trip_formatters.dart';

void main() {
  TripModel trip(String name, DateTime startedAt, TripStatus status) =>
      TripModel(
        id: name + startedAt.toIso8601String(),
        destinationName: name,
        latitude: 1,
        longitude: 2,
        startedAt: startedAt,
        status: status,
        endedAt: startedAt.add(const Duration(minutes: 12)),
      );

  test('formats durations and distances without inventing values', () {
    expect(formatTripDuration(null), 'In progress');
    expect(formatTripDuration(const Duration(seconds: 42)), '42s');
    expect(formatTripDuration(const Duration(minutes: 12)), '12m');
    expect(formatTripDuration(const Duration(hours: 1, minutes: 5)), '1h 5m');
    expect(formatDistanceMeters(null), 'Not recorded');
    expect(formatDistanceMeters(950), '950 m');
    expect(formatDistanceMeters(1500), '1.5 km');
  });

  test('formats times in 12-hour and 24-hour form', () {
    expect(formatTripTime(DateTime(2026, 1, 1, 0, 5)), '12:05 AM');
    expect(formatTripTime(DateTime(2026, 1, 1, 12, 0)), '12:00 PM');
    expect(formatTripTime(DateTime(2026, 1, 1, 13, 45)), '1:45 PM');
    expect(
      formatTripTime(DateTime(2026, 1, 1, 0, 5), use24Hour: true),
      '00:05',
    );
    expect(
      formatTripTime(DateTime(2026, 1, 1, 12, 0), use24Hour: true),
      '12:00',
    );
    expect(
      formatTripTime(DateTime(2026, 1, 1, 13, 45), use24Hour: true),
      '13:45',
    );
  });

  test('groups trips by day newest first', () {
    final older = DateTime(2026, 1, 1, 8);
    final newer = DateTime(2026, 1, 2, 8);
    final grouped = groupTripsByDate([
      trip('A', older, TripStatus.completed),
      trip('B', newer, TripStatus.alarmTriggered),
      trip('C', newer.add(const Duration(hours: 1)), TripStatus.cancelled),
    ]);

    expect(grouped.keys.toList(), [DateTime(2026, 1, 2), DateTime(2026, 1, 1)]);
    expect(grouped[DateTime(2026, 1, 2)]!.first.destinationName, 'C');
  });

  test('filters by destination text and status', () {
    final trips = [
      trip('Central Station', DateTime(2026, 1, 1), TripStatus.completed),
      trip('Central Park', DateTime(2026, 1, 2), TripStatus.cancelled),
    ];

    expect(filterTrips(trips, query: 'central').length, 2);
    expect(
      filterTrips(trips, query: 'station').single.destinationName,
      'Central Station',
    );
    expect(
      filterTrips(trips, status: TripStatus.cancelled).single.destinationName,
      'Central Park',
    );
    expect(filterTrips(trips, query: 'missing'), isEmpty);
  });
}

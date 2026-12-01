import 'package:flutter/widgets.dart';
import 'package:wakepoint/models/trip_model.dart';

DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String formatTripDuration(Duration? duration) {
  if (duration == null) return 'In progress';
  final seconds = duration.inSeconds;
  if (seconds < 60) return '${seconds}s';
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  if (hours > 0) return '${hours}h ${minutes}m';
  return '${minutes}m';
}

String formatTripDate(DateTime value) {
  final date = dateOnly(value);
  final now = dateOnly(DateTime.now());
  final difference = now.difference(date).inDays;
  if (difference == 0) return 'Today';
  if (difference == 1) return 'Yesterday';
  return '${_month(value.month)} ${value.day}, ${value.year}';
}

String formatTripTime(DateTime value, {bool use24Hour = false}) {
  final minute = value.minute.toString().padLeft(2, '0');
  if (use24Hour) {
    return '${value.hour.toString().padLeft(2, '0')}:$minute';
  }
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final suffix = value.hour < 12 ? 'AM' : 'PM';
  return '$hour:$minute $suffix';
}

/// Formats [value] using the device's 12/24-hour preference.
String formatTripTimeFor(BuildContext context, DateTime value) =>
    formatTripTime(
      value,
      use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
    );

String formatDistanceMeters(double? meters) {
  if (meters == null) return 'Not recorded';
  if (meters >= 1000) return '${(meters / 1000).toStringAsFixed(1)} km';
  return '${meters.round()} m';
}

/// Groups trips by calendar day, newest day first and newest trip first.
Map<DateTime, List<TripModel>> groupTripsByDate(List<TripModel> trips) {
  final grouped = <DateTime, List<TripModel>>{};
  for (final trip in trips) {
    grouped.putIfAbsent(dateOnly(trip.startedAt), () => []).add(trip);
  }
  final keys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
  final result = <DateTime, List<TripModel>>{};
  for (final key in keys) {
    final dayTrips = grouped[key]!
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    result[key] = dayTrips;
  }
  return result;
}

List<TripModel> filterTrips(
  List<TripModel> trips, {
  String query = '',
  TripStatus? status,
}) {
  final normalized = query.trim().toLowerCase();
  return trips.where((trip) {
    if (status != null && trip.status != status) return false;
    if (normalized.isEmpty) return true;
    return trip.destinationName.toLowerCase().contains(normalized);
  }).toList();
}

String _month(int month) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return months[month - 1];
}

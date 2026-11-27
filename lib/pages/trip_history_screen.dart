import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/pages/trip_detail_screen.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';
import 'package:wakepoint/utils/trip_formatters.dart';

class TripHistoryScreen extends ConsumerStatefulWidget {
  const TripHistoryScreen({super.key});

  @override
  ConsumerState<TripHistoryScreen> createState() => _TripHistoryScreenState();
}

class _TripHistoryScreenState extends ConsumerState<TripHistoryScreen> {
  String _query = '';
  TripStatus? _status;

  @override
  Widget build(BuildContext context) {
    final trips = ref.watch(tripNotifierProvider).history;
    final filtered = filterTrips(trips, query: _query, status: _status);
    final grouped = groupTripsByDate(filtered);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip history'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(112),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(s16, 0, s16, s12),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search destinations',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: s8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _statusChip(null, 'All'),
                      _statusChip(TripStatus.completed, 'Completed'),
                      _statusChip(TripStatus.alarmTriggered, 'Alarm'),
                      _statusChip(TripStatus.cancelled, 'Cancelled'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: trips.isEmpty
          ? _buildEmpty(context, filteredEmpty: false)
          : filtered.isEmpty
          ? _buildEmpty(context, filteredEmpty: true)
          : ListView(
              padding: const EdgeInsets.fromLTRB(s16, s8, s16, s32),
              children: [
                for (final entry in grouped.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: s12, bottom: s6),
                    child: Text(
                      formatTripDate(entry.key),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  for (final trip in entry.value)
                    _TripCard(
                      trip: trip,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              TripDetailScreen(tripId: trip.id),
                        ),
                      ),
                      onDelete: () => ref
                          .read(tripNotifierProvider.notifier)
                          .removeTripById(trip.id),
                    ),
                ],
              ],
            ),
    );
  }

  Widget _statusChip(TripStatus? status, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: s8),
      child: FilterChip(
        label: Text(label),
        selected: _status == status,
        onSelected: (_) => setState(() => _status = status),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context, {required bool filteredEmpty}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(s32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              filteredEmpty ? Icons.search_off : Icons.route_outlined,
              size: 56,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: s16),
            Text(
              filteredEmpty ? 'No matching trips' : 'No trips yet',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: s8),
            Text(
              filteredEmpty
                  ? 'Try a different destination name or status filter.'
                  : 'Start a trip from the home screen and it will appear '
                        'here when it finishes.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Theme.of(context).hintColor),
            ),
          ],
        ),
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.trip,
    required this.onTap,
    required this.onDelete,
  });

  final TripModel trip;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: s10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: _statusColor(theme).withValues(alpha: .14),
          foregroundColor: _statusColor(theme),
          child: Icon(_statusIcon),
        ),
        title: Text(
          trip.destinationName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${formatTripTime(trip.startedAt)} · '
          '${formatTripDuration(trip.duration)} · ${trip.status.label}',
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Trip actions',
          onSelected: (value) {
            if (value == 'delete') onDelete();
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'delete', child: Text('Delete trip')),
          ],
        ),
      ),
    );
  }

  IconData get _statusIcon {
    switch (trip.status) {
      case TripStatus.completed:
        return Icons.check_circle_outline;
      case TripStatus.alarmTriggered:
        return Icons.alarm_on;
      case TripStatus.cancelled:
        return Icons.cancel_outlined;
    }
  }

  Color _statusColor(ThemeData theme) {
    switch (trip.status) {
      case TripStatus.completed:
        return theme.colorScheme.primary;
      case TripStatus.alarmTriggered:
        return theme.colorScheme.tertiary;
      case TripStatus.cancelled:
        return theme.colorScheme.error;
    }
  }
}

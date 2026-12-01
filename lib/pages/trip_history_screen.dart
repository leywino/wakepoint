import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/design/app_colors.dart';
import 'package:wakepoint/design/app_tokens.dart';
import 'package:wakepoint/design/widgets/wake_components.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/pages/trip_detail_screen.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';
import 'package:wakepoint/utils/trip_formatters.dart';
import 'package:wakepoint/utils/unit_converter.dart';

class TripHistoryScreen extends ConsumerStatefulWidget {
  const TripHistoryScreen({super.key});

  @override
  ConsumerState<TripHistoryScreen> createState() => _TripHistoryScreenState();
}

class _TripHistoryScreenState extends ConsumerState<TripHistoryScreen> {
  String _query = '';
  TripStatus? _status;

  bool get _hasFilters => _query.isNotEmpty || _status != null;

  void _clearFilters() {
    setState(() {
      _query = '';
      _status = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final trips = ref.watch(
      tripNotifierProvider.select((state) => state.history),
    );
    final unitSystem = ref.watch(
      settingsNotifierProvider.select((state) => state.preferredUnitSystem),
    );
    final filtered = filterTrips(trips, query: _query, status: _status);
    final grouped = groupTripsByDate(filtered);
    final totalDistance = trips
        .map((trip) => trip.distanceMeters)
        .whereType<double>()
        .fold<double>(0, (sum, value) => sum + value);

    return Scaffold(
      appBar: AppBar(title: const Text('Trip history')),
      body: SafeArea(
        top: false,
        child: trips.isEmpty
            ? _buildEmpty()
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screen,
                  AppSpace.xs,
                  AppSpace.screen,
                  AppSpace.xxxl,
                ),
                children: [
                  WakeSectionHeader(
                    eyebrow: eyebrowYourJourneys,
                    title: '${trips.length} trips recorded',
                    subtitle: totalDistance > 0
                        ? '${UnitConverter.formatDistanceForDisplay(totalDistance, unitSystem)} travelled in total'
                        : 'Trips appear here once they finish.',
                  ),
                  AppSpace.hMd,
                  TextField(
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: 'Search destinations',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => _clearFilters(),
                            ),
                    ),
                  ),
                  AppSpace.hSm,
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _statusChip(null, 'All'),
                        _statusChip(TripStatus.completed, 'Completed'),
                        _statusChip(TripStatus.alarmTriggered, 'Alarm'),
                        _statusChip(TripStatus.cancelled, 'Cancelled'),
                      ],
                    ),
                  ),
                  AppSpace.hSm,
                  if (filtered.isEmpty)
                    _buildEmpty(filteredEmpty: true)
                  else
                    for (final entry in grouped.entries) ...[
                      Padding(
                        padding: const EdgeInsets.only(
                          top: AppSpace.md,
                          bottom: AppSpace.xs,
                        ),
                        child: Row(
                          children: [
                            Text(
                              formatTripDate(entry.key).toUpperCase(),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                    letterSpacing: 1.1,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(width: AppSpace.sm),
                            Expanded(
                              child: Divider(
                                color: Theme.of(context)
                                    .colorScheme
                                    .outlineVariant,
                              ),
                            ),
                            const SizedBox(width: AppSpace.sm),
                            Text(
                              '${entry.value.length}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      for (final trip in entry.value)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpace.xs),
                          child: _TripCard(
                            key: ValueKey(trip.id),
                            trip: trip,
                            unitSystem: unitSystem,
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
                        ),
                    ],
                ],
              ),
      ),
    );
  }

  Widget _statusChip(TripStatus? status, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpace.xs),
      child: FilterChip(
        label: Text(label),
        selected: _status == status,
        showCheckmark: false,
        onSelected: (_) => setState(() => _status = status),
      ),
    );
  }

  Widget _buildEmpty({bool filteredEmpty = false}) {
    return WakeEmptyState(
      compact: filteredEmpty,
      icon: filteredEmpty ? Icons.search_off_rounded : Icons.route_rounded,
      title: filteredEmpty ? 'No matching trips' : 'No trips yet',
      message: filteredEmpty
          ? 'Try a different destination name or status filter.'
          : 'Start a trip from the home screen and it will appear here when '
                'it finishes.',
      action: filteredEmpty && _hasFilters
          ? OutlinedButton.icon(
              onPressed: _clearFilters,
              icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
              label: const Text('Clear filters'),
            )
          : null,
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    super.key,
    required this.trip,
    required this.unitSystem,
    required this.onTap,
    required this.onDelete,
  });

  final TripModel trip;
  final UnitSystem unitSystem;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (statusColor, statusBackground) = _statusColors(context);

    return WakeSurface(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.sm,
        AppSpace.sm,
        AppSpace.xxs,
        AppSpace.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: statusBackground,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(_statusIcon, size: 21, color: statusColor),
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trip.destinationName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    formatTripTimeFor(context, trip.startedAt),
                    formatTripDuration(trip.duration),
                    if (trip.distanceMeters != null)
                      UnitConverter.formatDistanceForDisplay(
                        trip.distanceMeters!,
                        unitSystem,
                      ),
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.xs),
          WakeStatusPill(
            label: _statusLabel,
            color: statusColor,
            background: statusBackground,
            compact: true,
          ),
          PopupMenuButton<String>(
            tooltip: 'Trip actions',
            icon: Icon(
              Icons.more_vert_rounded,
              size: 20,
              color: colors.onSurfaceVariant,
            ),
            onSelected: (value) {
              if (value == 'delete') onDelete();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'delete', child: Text(labelDeleteTrip)),
            ],
          ),
        ],
      ),
    );
  }

  String get _statusLabel {
    switch (trip.status) {
      case TripStatus.completed:
        return 'Completed';
      case TripStatus.alarmTriggered:
        return 'Alarm';
      case TripStatus.cancelled:
        return 'Cancelled';
    }
  }

  IconData get _statusIcon {
    switch (trip.status) {
      case TripStatus.completed:
        return Icons.check_circle_outline_rounded;
      case TripStatus.alarmTriggered:
        return Icons.alarm_on_rounded;
      case TripStatus.cancelled:
        return Icons.cancel_outlined;
    }
  }

  (Color, Color) _statusColors(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final wake = context.wakeColors;
    switch (trip.status) {
      case TripStatus.completed:
        return (wake.success, wake.successContainer);
      case TripStatus.alarmTriggered:
        return (wake.onAlarmContainer, wake.alarmContainer);
      case TripStatus.cancelled:
        return (colors.error, colors.errorContainer);
    }
  }
}

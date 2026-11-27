import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/models/transport_mode.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';
import 'package:wakepoint/utils/trip_formatters.dart';

class TripDetailScreen extends ConsumerWidget {
  const TripDetailScreen({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(
      tripNotifierProvider.select((state) => state.tripById(tripId)),
    );
    if (trip == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(s24),
            child: Text('This trip is no longer available.'),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(trip.destinationName)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(s16, s8, s16, s32),
        children: [
          _TripMapPreview(trip: trip),
          const SizedBox(height: s16),
          _StatusBanner(trip: trip),
          const SizedBox(height: s16),
          const _SectionTitle('Details'),
          _DetailRow(
            icon: Icons.place_outlined,
            label: 'Destination',
            value: trip.destinationName,
          ),
          _DetailRow(
            icon: Icons.directions_transit,
            label: 'Transport',
            value: trip.transportMode.label,
          ),
          _DetailRow(
            icon: Icons.radar,
            label: 'Arrival radius',
            value: '${trip.arrivalRadiusMeters.round()} m',
          ),
          _DetailRow(
            icon: Icons.schedule,
            label: 'Started',
            value:
                '${formatTripDate(trip.startedAt)} · '
                '${formatTripTime(trip.startedAt)}',
          ),
          _DetailRow(
            icon: Icons.timer_outlined,
            label: 'Duration',
            value: formatTripDuration(trip.duration),
          ),
          _DetailRow(
            icon: Icons.straighten,
            label: 'Distance',
            value: trip.distanceMeters == null
                ? 'Not recorded'
                : formatDistanceMeters(trip.distanceMeters),
          ),
          const SizedBox(height: s16),
          const _SectionTitle('Timeline'),
          _TimelineTile(
            icon: Icons.play_circle_outline,
            title: 'Trip started',
            subtitle: formatTripTime(trip.startedAt),
            done: true,
          ),
          _TimelineTile(
            icon: Icons.alarm,
            title: 'Arrival alarm',
            subtitle: trip.alarmTriggered
                ? 'Triggered'
                : 'Not triggered during this trip',
            done: trip.alarmTriggered,
          ),
          _TimelineTile(
            icon: Icons.flag_outlined,
            title: trip.status == TripStatus.cancelled
                ? 'Trip cancelled'
                : 'Trip ended',
            subtitle: trip.endedAt == null
                ? 'Still in progress'
                : formatTripTime(trip.endedAt!),
            done: trip.endedAt != null,
            isLast: true,
          ),
          const SizedBox(height: s16),
          Text(
            trip.hasRoute
                ? 'Route recorded with ${trip.route.length} points.'
                : 'Route breadcrumbs were not recorded for this trip. '
                      'Distance is left unavailable rather than estimated.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _TripMapPreview extends StatelessWidget {
  const _TripMapPreview({required this.trip});

  final TripModel trip;

  @override
  Widget build(BuildContext context) {
    final points = trip.hasRoute
        ? trip.route.map((p) => LatLng(p.latitude, p.longitude)).toList()
        : [LatLng(trip.latitude, trip.longitude)];
    final center = points.first;
    return Semantics(
      label: 'Map preview for ${trip.destinationName}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 220,
          child: GoogleMap(
            initialCameraPosition: CameraPosition(target: center, zoom: 14),
            myLocationEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
            markers: {
              Marker(
                markerId: const MarkerId('destination'),
                position: LatLng(trip.latitude, trip.longitude),
              ),
            },
            circles: {
              Circle(
                circleId: const CircleId('arrival'),
                center: LatLng(trip.latitude, trip.longitude),
                radius: trip.arrivalRadiusMeters,
                strokeWidth: 2,
                fillColor: Colors.teal.withValues(alpha: .15),
              ),
            },
            polylines: trip.hasRoute
                ? {
                    Polyline(
                      polylineId: const PolylineId('route'),
                      points: points,
                      width: 4,
                    ),
                  }
                : {},
          ),
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.trip});

  final TripModel trip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (color, icon) = switch (trip.status) {
      TripStatus.completed => (theme.colorScheme.primary, Icons.check_circle),
      TripStatus.alarmTriggered => (theme.colorScheme.tertiary, Icons.alarm_on),
      TripStatus.cancelled => (theme.colorScheme.error, Icons.cancel),
    };
    return Container(
      padding: const EdgeInsets.all(s16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: s12),
          Expanded(
            child: Text(
              trip.status.label,
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ),
          Text(
            formatTripDuration(trip.duration),
            style: TextStyle(color: color),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: s6),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: s6),
      child: Row(
        children: [
          Icon(icon, size: s20, color: Theme.of(context).hintColor),
          const SizedBox(width: s12),
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _TimelineTile extends StatelessWidget {
  const _TimelineTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.done,
    this.isLast = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool done;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = done
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.outline;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(icon, color: color, size: s20),
            if (!isLast)
              Container(
                width: 2,
                height: 32,
                color: color.withValues(alpha: .3),
              ),
          ],
        ),
        const SizedBox(width: s12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

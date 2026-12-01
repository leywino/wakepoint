import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/design/app_colors.dart';
import 'package:wakepoint/design/app_tokens.dart';
import 'package:wakepoint/design/widgets/wake_components.dart';
import 'package:wakepoint/models/transport_mode.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';
import 'package:wakepoint/utils/trip_formatters.dart';
import 'package:wakepoint/utils/unit_converter.dart';

class TripDetailScreen extends ConsumerWidget {
  const TripDetailScreen({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(
      tripNotifierProvider.select((state) => state.tripById(tripId)),
    );
    final unitSystem = ref.watch(
      settingsNotifierProvider.select((state) => state.preferredUnitSystem),
    );

    if (trip == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const WakeEmptyState(
          icon: Icons.route_rounded,
          title: 'Trip not found',
          message: 'This trip is no longer available.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(trip.destinationName)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.xs,
          AppSpace.screen,
          AppSpace.xxxl,
        ),
        children: [
          _TripMapPreview(trip: trip),
          AppSpace.hMd,
          _StatusBanner(trip: trip),
          AppSpace.hMd,
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Duration',
                  value: formatTripDuration(trip.duration),
                  icon: Icons.timer_outlined,
                ),
              ),
              AppSpace.wXs,
              Expanded(
                child: _StatTile(
                  label: 'Distance',
                  value: trip.distanceMeters == null
                      ? 'Not recorded'
                      : UnitConverter.formatDistanceForDisplay(
                          trip.distanceMeters!,
                          unitSystem,
                        ),
                  icon: Icons.straighten_rounded,
                ),
              ),
              AppSpace.wXs,
              Expanded(
                child: _StatTile(
                  label: 'Arrival zone',
                  value: UnitConverter.formatDistanceForDisplay(
                    trip.arrivalRadiusMeters,
                    unitSystem,
                  ),
                  icon: Icons.radar_rounded,
                ),
              ),
            ],
          ),
          AppSpace.hXl,
          const WakeSectionHeader(eyebrow: 'Summary', title: 'Trip details'),
          AppSpace.hXs,
          WakeSurface(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.xxs,
            ),
            child: Column(
              children: [
                _DetailRow(
                  icon: Icons.place_outlined,
                  label: 'Destination',
                  value: trip.destinationName,
                ),
                const Divider(height: 1),
                _DetailRow(
                  icon: Icons.directions_transit_rounded,
                  label: 'Transport',
                  value: trip.transportMode.label,
                ),
                const Divider(height: 1),
                _DetailRow(
                  icon: Icons.event_outlined,
                  label: 'Started',
                  value:
                      '${formatTripDate(trip.startedAt)} · '
                      '${formatTripTimeFor(context, trip.startedAt)}',
                ),
                const Divider(height: 1),
                _DetailRow(
                  icon: Icons.flag_outlined,
                  label: 'Ended',
                  value: trip.endedAt == null
                      ? 'Still in progress'
                      : formatTripTimeFor(context, trip.endedAt!),
                ),
              ],
            ),
          ),
          AppSpace.hXl,
          const WakeSectionHeader(eyebrow: 'Timeline', title: 'What happened'),
          AppSpace.hXs,
          _TimelineTile(
            icon: Icons.play_circle_outline_rounded,
            title: 'Trip started',
            subtitle: formatTripTimeFor(context, trip.startedAt),
            done: true,
          ),
          _TimelineTile(
            icon: Icons.notifications_active_outlined,
            title: 'Arrival alarm',
            subtitle: trip.alarmTriggered
                ? 'Triggered at the destination'
                : 'Not triggered during this trip',
            done: trip.alarmTriggered,
          ),
          _TimelineTile(
            icon: Icons.flag_rounded,
            title: trip.status == TripStatus.cancelled
                ? 'Trip cancelled'
                : 'Trip ended',
            subtitle: trip.endedAt == null
                ? 'Still in progress'
                : formatTripTimeFor(context, trip.endedAt!),
            done: trip.endedAt != null,
            isLast: true,
          ),
          AppSpace.hSm,
          WakeInfoBanner(
            tone: WakeTone.info,
            dense: true,
            icon: Icons.route_rounded,
            message: trip.hasRoute
                ? 'Route recorded with ${trip.route.length} points.'
                : 'Route breadcrumbs were not recorded for this trip. '
                      'Distance is left unavailable rather than estimated.',
          ),
        ],
      ),
    );
  }
}

/// Theme-aware map preview. The dark style is loaded once and reused.
class _TripMapPreview extends StatefulWidget {
  const _TripMapPreview({required this.trip});

  final TripModel trip;

  @override
  State<_TripMapPreview> createState() => _TripMapPreviewState();
}

class _TripMapPreviewState extends State<_TripMapPreview> {
  static Future<String>? _darkStyleFuture;
  String? _darkStyle;
  bool _loadingStyle = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (!isDark) {
      _darkStyle = null;
      return;
    }
    if (_darkStyle != null || _loadingStyle) return;
    _loadingStyle = true;
    _darkStyleFuture ??= rootBundle.loadString(kaDarkModeJson);
    _darkStyleFuture!
        .then((style) {
          if (!mounted) return;
          setState(() {
            _darkStyle = style;
            _loadingStyle = false;
          });
        })
        .catchError((_) {
          if (!mounted) return;
          setState(() => _loadingStyle = false);
        });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final trip = widget.trip;
    final destination = LatLng(trip.latitude, trip.longitude);
    final points = trip.hasRoute
        ? trip.route.map((p) => LatLng(p.latitude, p.longitude)).toList()
        : [destination];
    final center = points.first;

    return Semantics(
      label: 'Map preview for ${trip.destinationName}',
      child: ClipRRect(
        borderRadius: AppRadius.card,
        child: SizedBox(
          height: AppLayout.mapPreviewHeight,
          child: Stack(
            children: [
              GoogleMap(
                initialCameraPosition: CameraPosition(target: center, zoom: 14),
                style: _darkStyle,
                myLocationEnabled: false,
                zoomControlsEnabled: false,
                compassEnabled: false,
                mapToolbarEnabled: false,
                markers: {
                  Marker(
                    markerId: const MarkerId('destination'),
                    position: destination,
                    icon: BitmapDescriptor.defaultMarkerWithHue(
                      BitmapDescriptor.hueCyan,
                    ),
                  ),
                },
                circles: {
                  Circle(
                    circleId: const CircleId('arrival'),
                    center: destination,
                    radius: trip.arrivalRadiusMeters,
                    strokeWidth: 2,
                    strokeColor: colors.primary,
                    fillColor: colors.primary.withValues(alpha: .14),
                  ),
                },
                polylines: trip.hasRoute
                    ? {
                        Polyline(
                          polylineId: const PolylineId('route'),
                          points: points,
                          width: 4,
                          color: colors.primary,
                        ),
                      }
                    : {},
              ),
              if (theme.brightness == Brightness.dark && _darkStyle == null)
                const Positioned.fill(
                  child: ColoredBox(
                    color: Color(0x66000000),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
              Positioned(
                left: AppSpace.sm,
                bottom: AppSpace.sm,
                child: WakeStatusPill(
                  label: trip.hasRoute
                      ? '${trip.route.length} route points'
                      : 'Destination only',
                  color: colors.onSurface,
                  background: colors.surface.withValues(alpha: .92),
                  icon: Icons.route_rounded,
                  compact: true,
                ),
              ),
            ],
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
    final wake = context.wakeColors;
    final (tone, title, color) = switch (trip.status) {
      TripStatus.completed => (
        WakeTone.success,
        'Trip completed',
        wake.success,
      ),
      TripStatus.alarmTriggered => (
        WakeTone.alarm,
        'You were woken on arrival',
        wake.onAlarmContainer,
      ),
      TripStatus.cancelled => (
        WakeTone.error,
        'Trip cancelled',
        Theme.of(context).colorScheme.error,
      ),
    };
    return WakeInfoBanner(
      tone: tone,
      icon: Icons.flag_rounded,
      title: title,
      message:
          '${formatTripDuration(trip.duration)} · started '
          '${formatTripDate(trip.startedAt)} at '
          '${formatTripTimeFor(context, trip.startedAt)}',
      action: WakeStatusPill(
        label: trip.status.label,
        color: color,
        background: color.withValues(alpha: .12),
        compact: true,
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return WakeSurface(
      padding: const EdgeInsets.all(AppSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: theme.colorScheme.primary),
          AppSpace.hXs,
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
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
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.xs),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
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
    final theme = Theme.of(context);
    final color = done ? theme.colorScheme.primary : theme.colorScheme.outline;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: .12),
              ),
              child: Icon(icon, color: color, size: 17),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 28,
                color: color.withValues(alpha: .25),
              ),
          ],
        ),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2, bottom: AppSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

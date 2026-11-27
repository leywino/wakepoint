import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/models/geofence.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/pages/alarm_screen.dart';
import 'package:wakepoint/providers/alarm/alarm_notifier.dart';
import 'package:wakepoint/providers/location/geofence_repository.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';
import 'package:wakepoint/providers/location/tracking_notifier.dart';
import 'package:wakepoint/providers/permissions/permission_notifier.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';
import 'package:wakepoint/utils/logger.dart';

class DiagnosticsScreen extends ConsumerStatefulWidget {
  const DiagnosticsScreen({super.key});

  @override
  ConsumerState<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends ConsumerState<DiagnosticsScreen> {
  GeofenceCapability? _capability;

  @override
  void initState() {
    super.initState();
    _loadCapability();
  }

  Future<void> _loadCapability() async {
    final capability = await ref.read(geofenceRepositoryProvider).capability();
    if (mounted) setState(() => _capability = capability);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsNotifierProvider);
    final locations = ref.watch(locationNotifierProvider).locations;
    final trips = ref.watch(tripNotifierProvider);
    final tracking = ref.watch(trackingNotifierProvider);
    final permissions = ref.watch(permissionNotifierProvider).asData?.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Diagnostics'),
        actions: [
          IconButton(
            tooltip: 'Copy diagnostic report',
            icon: const Icon(Icons.copy_all),
            onPressed: () =>
                _copyReport(settings, locations.length, trips.history.length),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(s16),
        children: [
          _section('App'),
          _row('Version', kAppVersion),
          _row('Platform', defaultTargetPlatform.name),
          _row('Onboarding complete', '${settings.onboardingCompleted}'),
          _section('Tracking'),
          _row('Tracking', '${tracking.isTracking}'),
          // Internal identifiers are only useful while debugging; keep them
          // out of shipped builds.
          if (kDebugMode) ...[
            _row('Active destination id', tracking.activeTripId ?? 'none'),
            _row('Active trip id', trips.activeTrip?.id ?? 'none'),
          ],
          _row('Approaching', '${tracking.isApproaching}'),
          _row('Last event', tracking.lastEventAt?.toIso8601String() ?? 'none'),
          _row('Saved destinations', '${locations.length}'),
          _row('Recorded trips', '${trips.history.length}'),
          _section('Geofencing'),
          _row('Supported', '${_capability?.supported ?? 'checking…'}'),
          _row(
            'Full-screen intent',
            '${_capability?.fullScreenIntentSupported ?? 'checking…'}',
          ),
          _row('Max regions', '${_capability?.maxMonitoredRegions ?? 'n/a'}'),
          _section('Permissions'),
          _row('Location', permissions?.locationPermission.name ?? 'loading'),
          _row('Notification', '${permissions?.notificationGranted ?? false}'),
          _row(
            'Battery unrestricted',
            '${permissions?.batteryOptimizationIgnored ?? false}',
          ),
          _section('Settings'),
          _row(
            'Persistent notification',
            '${settings.enablePersistentNotification}',
          ),
          _row('Approach alert', '${settings.isNotificationThresholdEnabled}'),
          _row(
            'Approach distance',
            '${settings.notificationDistanceThresholdKm} km',
          ),
          _row('Route recording', '${settings.routeRecordingEnabled}'),
          _section('Safe actions'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('Test arrival alert'),
            subtitle: const Text(
              'Plays the alarm screen without changing trip history',
            ),
            onTap: _testAlarm,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.refresh),
            title: const Text('Refresh capabilities'),
            onTap: _loadCapability,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.delete_sweep_outlined),
            title: const Text('Clear diagnostics logs'),
            onTap: () {
              clearRecentLogs();
              setState(() {});
              Fluttertoast.showToast(msg: 'Diagnostics logs cleared');
            },
          ),
          _section('Recent logs'),
          Container(
            constraints: const BoxConstraints(maxHeight: 320),
            padding: const EdgeInsets.all(s12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SingleChildScrollView(
              reverse: true,
              child: SelectableText(
                recentLogs.isEmpty
                    ? 'No logs recorded in this session.'
                    : recentLogs.join('\n'),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _testAlarm() {
    if (ref.read(trackingNotifierProvider).isTracking) {
      Fluttertoast.showToast(
        msg: 'Stop the active trip before testing alarms.',
      );
      return;
    }
    final destination = testDestination();
    ref.read(alarmNotifierProvider.notifier).triggerTest(destination);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AlarmScreen()),
    );
  }

  LocationModel testDestination() => LocationModel(
    id: 'diagnostics-test',
    name: 'Diagnostics test',
    latitude: 0,
    longitude: 0,
    isEnabled: false,
    radius: 150,
  );

  Future<void> _copyReport(
    SettingsState settings,
    int locationCount,
    int tripCount,
  ) async {
    final report = [
      'WakePoint diagnostics',
      'version: $kAppVersion',
      'platform: ${defaultTargetPlatform.name}',
      'tracking: ${ref.read(trackingNotifierProvider).isTracking}',
      'locations: $locationCount',
      'trips: $tripCount',
      if (kDebugMode)
        'activeTripId: ${ref.read(trackingNotifierProvider).activeTripId}',
      'geofenceSupported: ${_capability?.supported}',
      'fullScreenIntent: ${_capability?.fullScreenIntentSupported}',
      'settings: $settings',
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: report));
    if (mounted) Fluttertoast.showToast(msg: 'Diagnostic report copied');
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: s20, bottom: s4),
    child: Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.bold,
      ),
    ),
  );

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: s4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: s12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

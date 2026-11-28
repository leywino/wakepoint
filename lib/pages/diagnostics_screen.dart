import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/design/app_colors.dart';
import 'package:wakepoint/design/app_tokens.dart';
import 'package:wakepoint/design/widgets/wake_components.dart';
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
import 'package:wakepoint/services/map_availability.dart';
import 'package:wakepoint/utils/logger.dart';

class DiagnosticsScreen extends ConsumerStatefulWidget {
  const DiagnosticsScreen({super.key});

  @override
  ConsumerState<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends ConsumerState<DiagnosticsScreen> {
  GeofenceCapability? _capability;
  bool? _mapConfigured;

  @override
  void initState() {
    super.initState();
    _loadCapability();
    MapAvailability.isConfigured().then((configured) {
      if (mounted) setState(() => _mapConfigured = configured);
    });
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

    final theme = Theme.of(context);
    final wake = context.wakeColors;
    final healthy =
        (permissions?.notificationGranted ?? false) &&
        (_capability?.supported ?? false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Diagnostics'),
        actions: [
          IconButton(
            tooltip: 'Copy diagnostic report',
            icon: const Icon(Icons.copy_all_rounded),
            onPressed: () =>
                _copyReport(settings, locations.length, trips.history.length),
          ),
          IconButton(
            tooltip: 'Share diagnostics log',
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: _shareLogs,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.xs,
          AppSpace.screen,
          AppSpace.xxxl,
        ),
        children: [
          WakeSurface(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tracking.isTracking
                            ? 'Trip tracking is active'
                            : 'WakePoint is standing by',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    WakeStatusPill(
                      label: tracking.isTracking ? 'Tracking' : 'Idle',
                      color: tracking.isTracking
                          ? wake.success
                          : theme.colorScheme.primary,
                      background: tracking.isTracking
                          ? wake.successContainer
                          : theme.colorScheme.surfaceContainerHighest,
                      compact: true,
                    ),
                  ],
                ),
                AppSpace.hXs,
                Text(
                  healthy
                      ? 'Location and notification services are ready.'
                      : 'One or more services need attention. Review the checks '
                            'below before relying on an alarm.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                AppSpace.hMd,
                Wrap(
                  spacing: AppSpace.xs,
                  runSpacing: AppSpace.xs,
                  children: [
                    _checkPill(
                      'Location',
                      permissions?.locationPermission.name ?? 'loading…',
                      permissions?.locationPermission.name == 'always',
                    ),
                    _checkPill(
                      'Notifications',
                      permissions?.notificationGranted ?? false
                          ? 'granted'
                          : 'missing',
                      permissions?.notificationGranted ?? false,
                    ),
                    _checkPill(
                      'Geofencing',
                      _capability?.supported ?? false ? 'ready' : 'checking…',
                      _capability?.supported ?? false,
                    ),
                  ],
                ),
              ],
            ),
          ),
          AppSpace.hXl,
          _section('App'),
          _group([
            _row('Version', kAppVersion),
            _row('Platform', defaultTargetPlatform.name),
            _row('Onboarding complete', '${settings.onboardingCompleted}'),
            _row(
              'Map services',
              _mapConfigured == null
                  ? 'checking…'
                  : _mapConfigured!
                  ? 'configured'
                  : 'missing API key',
            ),
          ]),
          AppSpace.hXl,
          _section('Tracking'),
          _group([
            _row('Tracking', '${tracking.isTracking}'),
            if (kDebugMode) ...[
              _row('Active destination id', tracking.activeTripId ?? 'none'),
              _row('Active trip id', trips.activeTrip?.id ?? 'none'),
            ],
            _row('Approaching', '${tracking.isApproaching}'),
            _row(
              'Last event',
              tracking.lastEventAt?.toIso8601String() ?? 'none',
            ),
            _row('Saved destinations', '${locations.length}'),
            _row('Recorded trips', '${trips.history.length}'),
          ]),
          AppSpace.hXl,
          _section('Geofencing'),
          _group([
            _row('Supported', '${_capability?.supported ?? 'checking…'}'),
            _row(
              'Full-screen intent',
              '${_capability?.fullScreenIntentSupported ?? 'checking…'}',
            ),
            _row('Max regions', '${_capability?.maxMonitoredRegions ?? 'n/a'}'),
          ]),
          AppSpace.hXl,
          _section('Permissions'),
          _group([
            _row('Location', permissions?.locationPermission.name ?? 'loading'),
            _row(
              'Notification',
              '${permissions?.notificationGranted ?? false}',
            ),
            _row(
              'Battery unrestricted',
              '${permissions?.batteryOptimizationIgnored ?? false}',
            ),
          ]),
          AppSpace.hXl,
          _section('Settings'),
          _group([
            _row(
              'Persistent notification',
              '${settings.enablePersistentNotification}',
            ),
            _row(
              'Approach alert',
              '${settings.isNotificationThresholdEnabled}',
            ),
            _row(
              'Approach distance',
              '${settings.notificationDistanceThresholdKm} km',
            ),
            _row('Route recording', '${settings.routeRecordingEnabled}'),
          ]),
          AppSpace.hXl,
          _section('Safe actions'),
          _group([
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
              leading: const Icon(Icons.refresh_rounded),
              title: const Text('Refresh capabilities'),
              onTap: _loadCapability,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.ios_share_rounded),
              title: const Text('Share diagnostic log'),
              subtitle: const Text(
                'Persisted breadcrumbs, redacted, capped at 400 lines',
              ),
              onTap: _shareLogs,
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
          ]),
          AppSpace.hXl,
          _section('Recent logs'),
          Container(
            constraints: const BoxConstraints(maxHeight: 320),
            padding: const EdgeInsets.all(AppSpace.sm),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: AppRadius.control,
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

  Future<void> _shareLogs() async {
    try {
      final file = await createDiagnosticReportFile();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/plain')],
          subject: 'WakePoint diagnostics',
        ),
      );
    } catch (_) {
      Fluttertoast.showToast(msg: 'Could not create the log file.');
    }
  }

  Widget _checkPill(String label, String value, bool ok) {
    final colors = Theme.of(context).colorScheme;
    final wake = context.wakeColors;
    return WakeStatusPill(
      label: '$label: $value',
      color: ok ? wake.success : colors.onSurfaceVariant,
      background: ok ? wake.successContainer : colors.surfaceContainerHighest,
      icon: ok ? Icons.check_rounded : Icons.priority_high_rounded,
      compact: true,
    );
  }

  Widget _group(List<Widget> children) {
    return WakeSurface(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.xxs,
      ),
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            Material(color: Colors.transparent, child: children[index]),
            if (index != children.length - 1) const Divider(height: 1),
          ],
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

  Widget _section(String title) => WakeSectionHeader(title: title);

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

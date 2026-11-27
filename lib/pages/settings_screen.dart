import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/design/app_motion.dart';
import 'package:wakepoint/design/app_tokens.dart';
import 'package:wakepoint/design/widgets/wake_components.dart';
import 'package:wakepoint/pages/data_management_screen.dart';
import 'package:wakepoint/pages/diagnostics_screen.dart';
import 'package:wakepoint/pages/trip_history_screen.dart';
import 'package:wakepoint/providers/location/geofence_repository.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';
import 'package:wakepoint/providers/location/tracking_notifier.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';
import 'package:wakepoint/services/notification_service.dart';
import 'package:wakepoint/services/widget_service.dart';
import 'package:wakepoint/utils/error_handler.dart';
import 'package:wakepoint/utils/unit_converter.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  bool _fullScreenGranted = false;
  bool _batteryGranted = false;

  bool get _isApple =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _checkPermissions() async {
    if (_isApple) {
      if (mounted) {
        setState(() {
          _fullScreenGranted = false;
          _batteryGranted = false;
        });
      }
      return;
    }
    final fullScreenStatus = await ref
        .read(geofenceRepositoryProvider)
        .canUseFullScreenIntent();
    final batteryStatus = await Permission.ignoreBatteryOptimizations.isGranted;

    if (!mounted) return;

    setState(() {
      _fullScreenGranted = fullScreenStatus;
      _batteryGranted = batteryStatus;
    });
  }

  Future<void> _requestFullScreenPermission() async {
    await ref.read(geofenceRepositoryProvider).openAlarmPresentationSettings();
    if (!mounted) return;
    await _checkPermissions();
  }

  Future<void> _requestBatteryPermission() async {
    final status = await Permission.ignoreBatteryOptimizations.request();
    if (!mounted) return;
    setState(() => _batteryGranted = status.isGranted);
  }

  Future<void> _confirmClearAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all data?'),
        content: const Text(
          'This removes every saved destination, the active trip and all '
          'recorded trip history. Your settings are kept. This cannot be '
          'undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear data'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final tracking = ref.read(trackingNotifierProvider.notifier);
    if (ref.read(trackingNotifierProvider).isTracking) {
      await tracking.stopTracking();
    }
    await ref.read(locationNotifierProvider.notifier).clear();
    await ref.read(tripNotifierProvider.notifier).clearAll();
    try {
      await ref.read(notificationServiceProvider).cancelAlarmNotification();
    } catch (error, stackTrace) {
      // Data is already cleared, so do not fail the whole action, but do not
      // hide the failure either: a stale alarm notification is user-visible.
      ErrorHandler.report(error, stackTrace: stackTrace, tag: 'SettingsScreen');
    }
    await ref.read(widgetServiceProvider).clear();
    if (!mounted) return;
    Fluttertoast.showToast(msg: 'All WakePoint data cleared');
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text(sectionSettings)),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.xs,
          AppSpace.screen,
          AppSpace.xxxl,
        ),
        children: [
          const WakeSectionHeader(title: sectionGeneral),
          AppSpace.hXs,
          _group([
            _buildThemeSelection(settings, notifier),
            _buildUnitSystemSelection(settings, notifier),
          ]),
          AppSpace.hLg,
          const WakeSectionHeader(title: sectionTracking),
          AppSpace.hXs,
          _group([_buildTrackingSettings(settings, notifier)]),
          AppSpace.hLg,
          const WakeSectionHeader(title: sectionAlarm),
          AppSpace.hXs,
          _group([_AlarmSettingsSection(showSoundSelector: !_isApple)]),
          if (!_isApple) ...[
            AppSpace.hXl,
            const WakeSectionHeader(
              eyebrow: 'While travelling',
              title: sectionNotifications,
            ),
            AppSpace.hXs,
            _group([_buildNotificationSettings(settings, notifier)]),
          ],
          AppSpace.hLg,
          const WakeSectionHeader(eyebrow: 'Activity', title: sectionHistory),
          AppSpace.hXs,
          _group([_buildHistorySettings()]),
          AppSpace.hLg,
          const WakeSectionHeader(eyebrow: 'Storage', title: sectionData),
          AppSpace.hXs,
          _group([_buildDataSettings()]),
          if (!_isApple && (!_fullScreenGranted || !_batteryGranted)) ...[
            AppSpace.hXl,
            const WakeSectionHeader(
              eyebrow: 'Reliability',
              title: sectionPermissions,
            ),
            AppSpace.hXs,
            _group([_buildPermissionSettings()]),
          ],
          AppSpace.hLg,
          const WakeSectionHeader(eyebrow: 'WakePoint', title: sectionAbout),
          AppSpace.hXs,
          _group([_buildAbout()]),
        ],
      ),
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

  Widget _buildThemeSelection(
    SettingsState settings,
    SettingsNotifier notifier,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.color_lens),
      title: const Text(labelTheme),
      subtitle: Text(
        _getThemeName(settings.theme),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      onTap: () => _showThemeDialog(settings, notifier),
    );
  }

  void _showThemeDialog(SettingsState settings, SettingsNotifier notifier) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              0,
              AppSpace.lg,
              AppSpace.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  titleSelectTheme,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                AppSpace.hXs,
                _buildThemeOption(
                  settings.theme,
                  AppTheme.system,
                  valSystemDefault,
                  Icons.brightness_auto_rounded,
                  notifier,
                ),
                _buildThemeOption(
                  settings.theme,
                  AppTheme.light,
                  valLightMode,
                  Icons.light_mode_outlined,
                  notifier,
                ),
                _buildThemeOption(
                  settings.theme,
                  AppTheme.dark,
                  valDarkMode,
                  Icons.dark_mode_outlined,
                  notifier,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildThemeOption(
    AppTheme current,
    AppTheme value,
    String label,
    IconData icon,
    SettingsNotifier notifier,
  ) {
    final selected = current == value;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.xs),
      child: WakeSurface(
        color: selected
            ? Theme.of(context).colorScheme.primaryContainer
                  .withValues(alpha: .45)
            : null,
        onTap: () {
          notifier.setTheme(value);
          Navigator.pop(context);
        },
        child: Row(
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
            ),
            AnimatedSwitcher(
              duration: AppMotion.of(context, AppMotionTokens.fast),
              child: selected
                  ? Icon(
                      Icons.check_circle_rounded,
                      key: const ValueKey('selected'),
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  String _getThemeName(AppTheme theme) {
    switch (theme) {
      case AppTheme.light:
        return valLightMode;
      case AppTheme.dark:
        return valDarkMode;
      default:
        return valSystemDefault;
    }
  }

  Widget _buildUnitSystemSelection(
    SettingsState settings,
    SettingsNotifier notifier,
  ) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.straighten),
      title: const Text(labelUnitSystem),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<UnitSystem>(
            value: settings.preferredUnitSystem,
            isDense: true,
            borderRadius: AppRadius.control,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
            items: UnitSystem.values.map((system) {
              return DropdownMenuItem(
                value: system,
                child: Text(UnitConverter.getUnitSystemLabels()[system.index]),
              );
            }).toList(),
            onChanged: (newSystem) {
              if (newSystem != null) {
                notifier.setPreferredUnitSystem(newSystem);
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTrackingSettings(
    SettingsState settings,
    SettingsNotifier notifier,
  ) {
    return Column(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.notifications_active_outlined),
          title: const Text(labelNotifyWhenNearby),
          subtitle: const Text(descNotifyWhenNearby),
          value: settings.isNotificationThresholdEnabled,
          onChanged: (value) {
            notifier.setIsNotificationThresholdEnabled(value);
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.radar_rounded),
          title: const Text(labelTrackingRadius),
          trailing: DropdownButton<double>(
            value: settings.notificationDistanceThresholdKm,
            items: kcDistanceNumberList.map((distance) {
              return DropdownMenuItem<double>(
                value: distance,
                child: Text(
                  UnitConverter.formatThresholdForDisplay(
                    distance,
                    settings.preferredUnitSystem,
                  ),
                ),
              );
            }).toList(),
            onChanged: settings.isNotificationThresholdEnabled
                ? (newValue) {
                    if (newValue != null) {
                      notifier.setNotificationDistanceThresholdKm(newValue);
                    }
                  }
                : null,
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationSettings(
    SettingsState settings,
    SettingsNotifier notifier,
  ) {
    return Column(
      children: [
        // The persistent trip notification is an Android ongoing-notification
        // concept. iOS arrival alerts are delivered by Core Location and
        // UNUserNotificationCenter, so a toggle here would do nothing.
        if (!_isApple)
          SettingsSwitchTile(
            title: labelPersistentNotification,
            value: settings.enablePersistentNotification,
            onChanged: (value) =>
                notifier.setEnablePersistentNotification(value),
            icon: Icons.push_pin,
            subtitle: descEnablePersistent,
          ),
      ],
    );
  }

  Widget _buildPermissionSettings() {
    return Column(
      children: [
        if (!_fullScreenGranted)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.fullscreen),
            title: const Text('Full-screen alarm access'),
            subtitle: const Text(msgOverlayNeededForAlerts),
            trailing: ElevatedButton(
              onPressed: _requestFullScreenPermission,
              child: const Text(btnGrant),
            ),
          ),
        if (!_fullScreenGranted && !_batteryGranted) sizedBoxH10,
        if (!_batteryGranted)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.battery_alert),
            title: const Text(permBattery),
            subtitle: const Text(msgBatteryNeededForPersistence),
            trailing: ElevatedButton(
              onPressed: _requestBatteryPermission,
              child: const Text(btnGrant),
            ),
          ),
      ],
    );
  }

  Widget _buildHistorySettings() {
    final history = ref.watch(tripNotifierProvider).history;
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.history),
          title: const Text('Trip history'),
          subtitle: Text(
            history.isEmpty
                ? 'No trips recorded yet'
                : '${history.length} recorded trip(s)',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const TripHistoryScreen()),
          ),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.route_outlined),
          title: const Text('Record route breadcrumbs'),
          subtitle: const Text(
            'Stores location points while WakePoint is open. Uses more storage '
            'and battery; off by default.',
          ),
          value: ref.watch(settingsNotifierProvider).routeRecordingEnabled,
          onChanged: (value) => ref
              .read(settingsNotifierProvider.notifier)
              .setRouteRecordingEnabled(value),
        ),
      ],
    );
  }

  Widget _buildDataSettings() {
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.import_export),
          title: const Text('Data & backup'),
          subtitle: const Text(
            'Export or import destinations and trip history',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const DataManagementScreen(),
            ),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            Icons.delete_forever,
            color: Theme.of(context).colorScheme.error,
          ),
          title: Text(
            'Clear all data',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          subtitle: const Text('Remove destinations, active trip and history'),
          onTap: _confirmClearAllData,
        ),
      ],
    );
  }

  Widget _buildAbout() {
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.info_outline),
          title: const Text('WakePoint'),
          subtitle: const Text('Version $kAppVersion'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _showAbout,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.troubleshoot),
          title: const Text('Diagnostics'),
          subtitle: const Text(
            'Capabilities, permissions, recent logs and safe alarm test',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const DiagnosticsScreen()),
          ),
        ),
      ],
    );
  }

  Future<void> _showAbout() {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('About WakePoint'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Version $kAppVersion'),
              const SizedBox(height: s12),
              const Text(
                'WakePoint stores destinations, settings and trip history on '
                'this device. Backups are created only when you export them.',
              ),
              const SizedBox(height: s12),
              Text(
                _isApple
                    ? 'On iPhone, arrival detection uses iOS region monitoring '
                          'and local notifications. It is best-effort and can '
                          'be delayed by Low Power Mode or if the app is '
                          'force-quit.'
                    : 'On Android, arrival detection uses Play Services '
                          'geofencing. Battery savers may delay alerts; '
                          'full-screen alarm access and unrestricted battery '
                          'use improve reliability but are not guarantees.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class SettingsSectionTitle extends StatelessWidget {
  const SettingsSectionTitle({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: s6),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _AlarmSettingsSection extends ConsumerWidget {
  const _AlarmSettingsSection({required this.showSoundSelector});

  /// Android plays a native ringtone/alarm tone. iOS currently relies on the
  /// system notification sound, so exposing an in-app tone picker there would
  /// be misleading.
  final bool showSoundSelector;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);

    return Column(
      children: [
        SettingsSwitchTile(
          title: labelVibration,
          icon: Icons.vibration,
          value: settings.enableAlarmVibration,
          onChanged: notifier.setEnableAlarmVibration,
        ),
        if (showSoundSelector)
          SettingsDropdownTile(
            title: labelAlarmSound,
            icon: Icons.music_note,
            value: _getAlarmSoundLabel(settings.alarmSoundType),
            options: [
              _getAlarmSoundLabel(AlarmSoundType.ringtone),
              _getAlarmSoundLabel(AlarmSoundType.alarm),
            ],
            onChanged: (value) {
              if (value != null) {
                notifier.setAlarmSoundType(_getAlarmSoundTypeFromString(value));
              }
            },
          ),
        _buildAlarmDurationDropdownRow(settings, notifier),
      ],
    );
  }

  Widget _buildAlarmDurationDropdownRow(
    SettingsState settings,
    SettingsNotifier notifier,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.timer_outlined),
      title: const Text(labelAlarmDuration),
      trailing: DropdownButton<int>(
        value: settings.alarmPlaybackDurationSeconds,
        items: const [
          DropdownMenuItem(
            value: alarmDurationDismissed,
            child: Text(alarmDurationLabelDismissed),
          ),
          DropdownMenuItem(
            value: alarmDuration15s,
            child: Text(alarmDurationLabel15s),
          ),
          DropdownMenuItem(
            value: alarmDuration30s,
            child: Text(alarmDurationLabel30s),
          ),
          DropdownMenuItem(
            value: alarmDuration60s,
            child: Text(alarmDurationLabel60s),
          ),
          DropdownMenuItem(
            value: alarmDuration90s,
            child: Text(alarmDurationLabel90s),
          ),
        ],
        onChanged: (value) {
          if (value != null) {
            notifier.setAlarmPlaybackDurationSeconds(value);
          }
        },
      ),
    );
  }

  String _getAlarmSoundLabel(AlarmSoundType type) {
    switch (type) {
      case AlarmSoundType.ringtone:
        return valRingtone;
      case AlarmSoundType.alarm:
        return valAlarm;
    }
  }

  AlarmSoundType _getAlarmSoundTypeFromString(String value) {
    switch (value) {
      case valRingtone:
        return AlarmSoundType.ringtone;
      case valAlarm:
        return AlarmSoundType.alarm;
      default:
        return AlarmSoundType.ringtone;
    }
  }
}

class SettingsSwitchTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool disabled;

  const SettingsSwitchTile({
    super.key,
    required this.title,
    required this.icon,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      secondary: Icon(icon),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      value: value,
      onChanged: disabled ? null : onChanged,
    );
  }
}

class SettingsDropdownTile extends StatelessWidget {
  final String title;
  final String value;
  final List<String> options;
  final ValueChanged<String?>? onChanged;
  final IconData icon;

  const SettingsDropdownTile({
    super.key,
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
    this.icon = Icons.arrow_drop_down,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      trailing: DropdownButton<String>(
        value: value,
        items: options
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}

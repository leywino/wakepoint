import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/utils/unit_converter.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  bool _overlayGranted = false;
  bool _batteryGranted = false;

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
    final overlayStatus = await Permission.systemAlertWindow.isGranted;
    final batteryStatus = await Permission.ignoreBatteryOptimizations.isGranted;

    if (!mounted) return;

    setState(() {
      _overlayGranted = overlayStatus;
      _batteryGranted = batteryStatus;
    });
  }

  Future<void> _requestOverlayPermission() async {
    final status = await Permission.systemAlertWindow.request();

    if (!mounted) return;
    setState(() => _overlayGranted = status.isGranted);

    if (status.isGranted) {
      await ref
          .read(settingsNotifierProvider.notifier)
          .setUseOverlayAlarmFeature(true);
    }
  }

  Future<void> _requestBatteryPermission() async {
    final status = await Permission.ignoreBatteryOptimizations.request();
    if (!mounted) return;
    setState(() => _batteryGranted = status.isGranted);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(s16),
        children: [
          const _SettingsHeader(title: sectionSettings),
          verticalSpaceMedium,
          const SettingsSectionTitle(title: sectionGeneral),
          _buildThemeSelection(settings, notifier),
          _buildUnitSystemSelection(settings, notifier),
          verticalSpaceMedium,
          const SettingsSectionTitle(title: sectionTracking),
          _buildTrackingSettings(settings, notifier),
          verticalSpaceMedium,
          const SettingsSectionTitle(title: sectionAlarm),
          _AlarmSettingsSection(overlayGranted: _overlayGranted),
          verticalSpaceMedium,
          const SettingsSectionTitle(title: sectionNotifications),
          _buildNotificationSettings(settings, notifier),
          verticalSpaceMedium,
          if (!_overlayGranted || !_batteryGranted) ...[
            const SettingsSectionTitle(title: sectionPermissions),
            _buildPermissionSettings(),
            verticalSpaceMedium,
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
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(s16)),
      ),
      builder: (context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(s8),
              child: Text(titleSelectTheme, style: TextStyle(fontSize: s18)),
            ),
            _buildThemeOption(
              notifier,
              settings.theme,
              AppTheme.system,
              valSystemDefault,
            ),
            _buildThemeOption(
              notifier,
              settings.theme,
              AppTheme.light,
              valLightMode,
            ),
            _buildThemeOption(
              notifier,
              settings.theme,
              AppTheme.dark,
              valDarkMode,
            ),
            sizedBoxH10,
          ],
        );
      },
    );
  }

  Widget _buildThemeOption(
    SettingsNotifier notifier,
    AppTheme current,
    AppTheme value,
    String label,
  ) {
    return RadioGroup<AppTheme>(
      groupValue: current,
      onChanged: (newTheme) {
        if (newTheme != null) {
          notifier.setTheme(newTheme);
          Navigator.pop(context);
        }
      },
      child: RadioListTile<AppTheme>(title: Text(label), value: value),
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
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.straighten),
      title: const Text(labelUnitSystem),
      trailing: DropdownButton<UnitSystem>(
        value: settings.preferredUnitSystem,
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
        SettingsSwitchTile(
          title: labelPersistentNotification,
          value: settings.enablePersistentNotification,
          onChanged: (value) => notifier.setEnablePersistentNotification(value),
          icon: Icons.push_pin,
          subtitle: descEnablePersistent,
        ),
      ],
    );
  }

  Widget _buildPermissionSettings() {
    return Column(
      children: [
        if (!_overlayGranted)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.window),
            title: const Text(permOverlay),
            subtitle: const Text(msgOverlayNeededForAlerts),
            trailing: ElevatedButton(
              onPressed: _requestOverlayPermission,
              child: const Text(btnGrant),
            ),
          ),
        if (!_overlayGranted && !_batteryGranted) sizedBoxH10,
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

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      title,
      style: TextStyle(
        fontSize: s32,
        fontWeight: FontWeight.bold,
        color: theme.colorScheme.onSurface,
      ),
    );
  }
}

class _AlarmSettingsSection extends ConsumerWidget {
  const _AlarmSettingsSection({required this.overlayGranted});

  final bool overlayGranted;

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
        SettingsSwitchTile(
          title: labelUseOverlayAlarm,
          subtitle: msgOverlayRequired,
          icon: Icons.layers,
          disabled: !overlayGranted,
          value: settings.useOverlayAlarmFeature,
          onChanged: overlayGranted ? notifier.setUseOverlayAlarmFeature : null,
        ),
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
    final isDisabled = !settings.useOverlayAlarmFeature;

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
        onChanged: isDisabled
            ? null
            : (value) {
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

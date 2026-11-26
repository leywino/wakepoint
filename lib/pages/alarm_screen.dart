import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/providers/alarm/alarm_notifier.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/providers/location/tracking_notifier.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/services/alarm_service.dart';

class AlarmScreen extends ConsumerStatefulWidget {
  const AlarmScreen({super.key});

  @override
  ConsumerState<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends ConsumerState<AlarmScreen>
    with TickerProviderStateMixin {
  late final AnimationController _iconAnimationController;
  late final AlarmService _alarmService;

  @override
  void initState() {
    super.initState();

    _iconAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _alarmService = ref.read(alarmServiceProvider);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final settings = ref.read(settingsNotifierProvider);
      _alarmService.startAlarm(
        enableVibration: settings.enableAlarmVibration,
        durationSeconds: settings.alarmPlaybackDurationSeconds,
        alarmSoundType: settings.alarmSoundType,
        vibrationPattern: settings.alarmVibrationPattern,
        vibrationIntensities: settings.alarmVibrationIntensities,
        onAlarmEnd: _onAlarmEnd,
      );
    });
  }

  void _onAlarmEnd() {
    if (!mounted) return;
    _stopAlarm();
  }

  Future<void> _stopAlarm() async {
    await ref.read(trackingNotifierProvider.notifier).stopTracking();
    ref.read(alarmNotifierProvider.notifier).dismiss();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _alarmService.stopAlarm();
    _iconAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final alarm = ref.watch(alarmNotifierProvider);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScaleTransition(
                scale: Tween(begin: 1.0, end: 1.2).animate(
                  CurvedAnimation(
                    parent: _iconAnimationController,
                    curve: Curves.easeInOut,
                  ),
                ),
                child: Icon(
                  Icons.alarm,
                  size: 100,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 30),
              Text(
                msgWakeUpNearStop,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
              if (alarm.destination != null) ...[
                const SizedBox(height: 12),
                Text(
                  alarm.destination!.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _stopAlarm,
                icon: const Icon(Icons.stop),
                label: const Text(btnStopAlarm),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

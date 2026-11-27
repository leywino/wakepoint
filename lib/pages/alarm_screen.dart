import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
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
  bool _handlingAction = false;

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
    if (_handlingAction) return;
    _handlingAction = true;
    HapticFeedback.mediumImpact();
    _alarmService.stopAlarm();
    final notifier = ref.read(trackingNotifierProvider.notifier);
    await notifier.stopTracking();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _snooze(Duration duration) async {
    if (_handlingAction) return;
    _handlingAction = true;
    HapticFeedback.selectionClick();
    _alarmService.stopAlarm();
    final scheduled = await ref
        .read(alarmNotifierProvider.notifier)
        .snooze(duration);
    if (!mounted) return;
    if (scheduled == null) {
      _handlingAction = false;
      Fluttertoast.showToast(
        msg: 'Could not schedule the snooze. Check notification permissions.',
      );
      return;
    }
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
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(s24),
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
                  Semantics(
                    header: true,
                    child: Text(
                      msgWakeUpNearStop,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  if (alarm.destination != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      alarm.destination!.name,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _stopAlarm,
                      icon: const Icon(Icons.stop),
                      label: const Text(btnStopAlarm),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: s16),
                      ),
                    ),
                  ),
                  const SizedBox(height: s16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _snooze(const Duration(minutes: 5)),
                          child: const Text('Snooze 5 min'),
                        ),
                      ),
                      const SizedBox(width: s12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _snooze(const Duration(minutes: 10)),
                          child: const Text('Snooze 10 min'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: s12),
                  Text(
                    'Snoozing keeps tracking active. WakePoint will alert you '
                    'again when the snooze ends.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

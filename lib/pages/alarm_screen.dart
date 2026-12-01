import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/design/app_colors.dart';
import 'package:wakepoint/design/app_motion.dart';
import 'package:wakepoint/design/app_tokens.dart';
import 'package:wakepoint/design/widgets/wake_components.dart';
import 'package:wakepoint/providers/alarm/alarm_notifier.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/providers/location/tracking_notifier.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/services/alarm_service.dart';
import 'package:wakepoint/utils/radius_calculator.dart';
import 'package:wakepoint/utils/trip_formatters.dart';
import 'package:wakepoint/utils/unit_converter.dart';

/// Full-screen wake-up alert. Designed to be understood at a glance when the
/// user is tired: what happened, where, and the single action that stops it.
class AlarmScreen extends ConsumerStatefulWidget {
  const AlarmScreen({super.key});

  @override
  ConsumerState<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends ConsumerState<AlarmScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _pulseController;
  late final AlarmService _alarmService;
  bool _handlingAction = false;
  bool _animationStarted = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _alarmService = ref.read(alarmServiceProvider);
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startAlarmAudio();
    });
  }

  void _startAlarmAudio() {
    if (_handlingAction) return;
    final settings = ref.read(settingsNotifierProvider);
    _alarmService.startAlarm(
      enableVibration: settings.enableAlarmVibration,
      durationSeconds: settings.alarmPlaybackDurationSeconds,
      alarmSoundType: settings.alarmSoundType,
      vibrationPattern: settings.alarmVibrationPattern,
      vibrationIntensities: settings.alarmVibrationIntensities,
      onAlarmEnd: _onAlarmEnd,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The alarm is deliberately foreground-only. Stop audio when the app is
    // covered or backgrounded, and restart it if the user comes back to an
    // alarm that is still active.
    if (state == AppLifecycleState.resumed) {
      if (mounted &&
          !_handlingAction &&
          ref.read(alarmNotifierProvider).isActive) {
        _startAlarmAudio();
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _alarmService.stopAlarm();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_animationStarted) return;
    _animationStarted = true;
    // Reduced motion: keep a static indicator instead of a pulsing loop.
    if (!AppMotion.reduced(context)) {
      _pulseController.repeat();
    }
  }

  void _onAlarmEnd() {
    if (!mounted || _handlingAction) return;
    _stopAlarm();
  }

  Future<void> _stopAlarm() async {
    if (_handlingAction) return;
    setState(() => _handlingAction = true);
    HapticFeedback.heavyImpact();
    _alarmService.stopAlarm();
    final tracking = ref.read(trackingNotifierProvider.notifier);
    await tracking.stopTracking();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _snooze(Duration duration) async {
    if (_handlingAction) return;
    setState(() => _handlingAction = true);
    HapticFeedback.selectionClick();
    _alarmService.stopAlarm();
    final scheduled = await ref
        .read(alarmNotifierProvider.notifier)
        .snooze(duration);
    if (!mounted) return;
    if (scheduled == null) {
      setState(() => _handlingAction = false);
      Fluttertoast.showToast(
        msg: 'Could not schedule the snooze. Check notification permissions.',
      );
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
    _alarmService.stopAlarm();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final alarm = ref.watch(alarmNotifierProvider);
    final destination = alarm.destination;
    final unitSystem = ref.watch(
      settingsNotifierProvider.select((state) => state.preferredUnitSystem),
    );

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Stack(
        children: [
          Positioned.fill(child: _buildGlow(theme)),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.xl,
                  vertical: AppSpace.lg,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          WakeStatusPill(
                            label: 'Alarm ringing',
                            icon: Icons.notifications_active_rounded,
                            color: context.wakeColors.onAlarmContainer,
                            background: context.wakeColors.alarmContainer,
                          ),
                          const Spacer(),
                          if (alarm.snoozeCount > 0)
                            WakeStatusPill(
                              label: alarm.snoozeCount == 1
                                  ? 'Snoozed once'
                                  : 'Snoozed ${alarm.snoozeCount}×',
                              color: theme.colorScheme.onSurfaceVariant,
                              background:
                                  theme.colorScheme.surfaceContainerHighest,
                              compact: true,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.xxl),
                      _buildPulse(theme),
                      const SizedBox(height: AppSpace.xl),
                      Semantics(
                        header: true,
                        liveRegion: true,
                        child: Text(
                          msgWakeUpNearStop,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            letterSpacing: -.4,
                          ),
                        ),
                      ),
                      if (destination != null) ...[
                        const SizedBox(height: AppSpace.lg),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.place_rounded,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: AppSpace.xxs),
                            Flexible(
                              child: Text(
                                destination.name,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.xs),
                        Text(
                          'Arrival detected within '
                          '${UnitConverter.formatDistanceForDisplay(effectiveArrivalRadius(destination.radius), unitSystem)} '
                          'of this destination.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (alarm.triggeredAt != null) ...[
                        const SizedBox(height: AppSpace.xxs),
                        Text(
                          'Alert raised at ${formatTripTimeFor(context, alarm.triggeredAt!)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpace.xxl),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _handlingAction ? null : _stopAlarm,
                          icon: _handlingAction
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.stop_circle_outlined),
                          label: const Text(btnStopAlarm),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(60),
                            backgroundColor: theme.colorScheme.error,
                            foregroundColor: theme.colorScheme.onError,
                            textStyle: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpace.md),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _handlingAction
                                  ? null
                                  : () => _snooze(const Duration(minutes: 5)),
                              icon: const Icon(Icons.snooze_rounded, size: 19),
                              label: const Text(labelSnooze5Min),
                            ),
                          ),
                          const SizedBox(width: AppSpace.sm),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _handlingAction
                                  ? null
                                  : () => _snooze(const Duration(minutes: 10)),
                              icon: const Icon(Icons.snooze_rounded, size: 19),
                              label: const Text(labelSnooze10Min),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.md),
                      Text(
                        'Snoozing keeps tracking active. WakePoint will alert '
                        'you again when the snooze ends.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: AppSpace.sm),
                      Text(
                        'Stopping the alarm also ends this trip.',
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
        ],
      ),
    );
  }

  Widget _buildGlow(ThemeData theme) {
    final alarmColor = context.wakeColors.alarm.withValues(alpha: .16);
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -.35),
            radius: .85,
            colors: [alarmColor, alarmColor.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }

  Widget _buildPulse(ThemeData theme) {
    final wake = context.wakeColors;
    final icon = Container(
      width: 108,
      height: 108,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: wake.alarmContainer,
      ),
      child: Icon(Icons.alarm_rounded, size: 52, color: wake.onAlarmContainer),
    );

    final reduced = AppMotion.reduced(context);
    return SizedBox(
      width: 220,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (!reduced)
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                final t = _pulseController.value;
                final scale = 1 + .35 * t;
                final opacity = (1 - t) * .35;
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 108,
                    height: 108,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: wake.alarm.withValues(alpha: opacity),
                        width: 2,
                      ),
                    ),
                  ),
                );
              },
            ),
          Transform.scale(
            scale: reduced
                ? 1
                : 1 + .03 * math.sin(_pulseController.value * math.pi),
            child: icon,
          ),
        ],
      ),
    );
  }
}

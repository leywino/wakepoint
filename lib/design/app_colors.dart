import 'package:material_ui/material_ui.dart';

/// Semantic colours that are not part of the Material colour scheme.
///
/// Material's scheme covers brand and error states; WakePoint also needs
/// tracking, arrival, warning and alarm states that must stay readable in both
/// themes. Keeping them in one extension avoids per-screen colour literals.
@immutable
class WakeColors extends ThemeExtension<WakeColors> {
  const WakeColors({
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.alarm,
    required this.alarmContainer,
    required this.onAlarmContainer,
    required this.arrival,
    required this.approach,
    required this.tracking,
    required this.surfaceSubtle,
  });

  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color alarm;
  final Color alarmContainer;
  final Color onAlarmContainer;
  final Color arrival;
  final Color approach;
  final Color tracking;
  final Color surfaceSubtle;

  static const WakeColors light = WakeColors(
    success: Color(0xFF2E7D4F),
    successContainer: Color(0xFFD9F2E3),
    onSuccessContainer: Color(0xFF06301A),
    warning: Color(0xFF9A6700),
    warningContainer: Color(0xFFFFE9B8),
    onWarningContainer: Color(0xFF2E1E00),
    alarm: Color(0xFFC2410C),
    alarmContainer: Color(0xFFFFE1D1),
    onAlarmContainer: Color(0xFF3B0A00),
    arrival: Color(0xFF0B6B66),
    approach: Color(0xFFB07A00),
    tracking: Color(0xFF2E7D4F),
    surfaceSubtle: Color(0xFFEDF4F1),
  );

  static const WakeColors dark = WakeColors(
    success: Color(0xFF7BDBA7),
    successContainer: Color(0xFF124A2C),
    onSuccessContainer: Color(0xFFC6F5D8),
    warning: Color(0xFFF2C66D),
    warningContainer: Color(0xFF4E3A00),
    onWarningContainer: Color(0xFFFFE3A6),
    alarm: Color(0xFFFFB59A),
    alarmContainer: Color(0xFF64210A),
    onAlarmContainer: Color(0xFFFFDBD0),
    arrival: Color(0xFF62D9CF),
    approach: Color(0xFFF2C66D),
    tracking: Color(0xFF7BDBA7),
    surfaceSubtle: Color(0xFF16211F),
  );

  @override
  WakeColors copyWith({
    Color? success,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? alarm,
    Color? alarmContainer,
    Color? onAlarmContainer,
    Color? arrival,
    Color? approach,
    Color? tracking,
    Color? surfaceSubtle,
  }) {
    return WakeColors(
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      alarm: alarm ?? this.alarm,
      alarmContainer: alarmContainer ?? this.alarmContainer,
      onAlarmContainer: onAlarmContainer ?? this.onAlarmContainer,
      arrival: arrival ?? this.arrival,
      approach: approach ?? this.approach,
      tracking: tracking ?? this.tracking,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
    );
  }

  @override
  WakeColors lerp(covariant WakeColors? other, double t) {
    if (other == null) return this;
    return WakeColors(
      success: Color.lerp(success, other.success, t)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      onSuccessContainer: Color.lerp(
        onSuccessContainer,
        other.onSuccessContainer,
        t,
      )!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
      alarm: Color.lerp(alarm, other.alarm, t)!,
      alarmContainer: Color.lerp(alarmContainer, other.alarmContainer, t)!,
      onAlarmContainer: Color.lerp(
        onAlarmContainer,
        other.onAlarmContainer,
        t,
      )!,
      arrival: Color.lerp(arrival, other.arrival, t)!,
      approach: Color.lerp(approach, other.approach, t)!,
      tracking: Color.lerp(tracking, other.tracking, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
    );
  }
}

extension WakeColorsX on BuildContext {
  /// Semantic colours, with a safe fallback for widget tests that pump a
  /// plain [ThemeData] instead of the app theme.
  WakeColors get wakeColors =>
      Theme.of(this).extension<WakeColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? WakeColors.dark
          : WakeColors.light);
}

import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/design/app_tokens.dart';

/// Motion helpers shared by every screen.
abstract final class AppMotion {
  /// True when the platform asks apps to avoid non-essential animation.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  /// Returns [duration], or zero when reduced motion is requested.
  static Duration of(BuildContext context, [Duration? duration]) =>
      reduced(context) ? Duration.zero : (duration ?? AppMotionTokens.normal);

  /// A short fade-through used for state changes inside a screen.
  static Widget switchTransition({
    required Widget child,
    required BuildContext context,
    Duration? duration,
  }) {
    return AnimatedSwitcher(
      duration: of(context, duration ?? AppMotionTokens.fast),
      switchInCurve: AppMotionTokens.standard,
      switchOutCurve: AppMotionTokens.exit,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: .985, end: 1).animate(animation),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Consistent page transition: a short fade with a small upward slide.
///
/// Registered globally in [WakeTheme], so every `MaterialPageRoute` in the app
/// gets the same motion without per-call widgets.
class WakePageTransitionsBuilder extends PageTransitionsBuilder {
  const WakePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.isFirst) return child;
    final reduce = AppMotion.reduced(context);
    if (reduce) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      );
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: AppMotionTokens.standard,
      reverseCurve: AppMotionTokens.exit,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(curved),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .035),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

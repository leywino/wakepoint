import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/design/app_colors.dart';
import 'package:wakepoint/design/app_motion.dart';
import 'package:wakepoint/design/app_tokens.dart';

/// A quietly elevated surface used for destinations, panels and cards.
class WakeSurface extends StatelessWidget {
  const WakeSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.md),
    this.color,
    this.borderColor,
    this.onTap,
    this.borderRadius = AppRadius.card,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final content = AnimatedContainer(
      duration: AppMotion.of(context, AppMotionTokens.fast),
      curve: AppMotionTokens.standard,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? scheme.surfaceContainerLow,
        borderRadius: borderRadius,
        border: Border.all(
          color: borderColor ?? scheme.outlineVariant,
          width: .8,
        ),
      ),
      child: child,
    );
    if (onTap == null) return content;
    return PressableScale(
      onTap: onTap,
      borderRadius: borderRadius,
      child: content,
    );
  }
}

/// A tappable child that compresses slightly while held. The only motion is a
/// composited scale, so it is cheap even inside long lists.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius = AppRadius.card,
    this.pressedScale = .98,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius borderRadius;
  final double pressedScale;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return Semantics(
      button: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedScale(
          scale: _pressed ? widget.pressedScale : 1,
          duration: AppMotion.of(context, AppMotionTokens.fast),
          curve: AppMotionTokens.standard,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Section heading with an optional eyebrow and trailing action.
class WakeSectionHeader extends StatelessWidget {
  const WakeSectionHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.trailing,
    this.padding = EdgeInsets.zero,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null)
                  Text(
                    eyebrow!.toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      letterSpacing: 1.1,
                    ),
                  ),
                if (eyebrow != null) const SizedBox(height: 2),
                Text(title, style: theme.textTheme.titleLarge),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpace.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Compact status label with a leading dot or icon.
class WakeStatusPill extends StatelessWidget {
  const WakeStatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.background,
    this.compact = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final Color? background;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: .12),
        borderRadius: AppRadius.pill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null)
            Icon(icon, size: compact ? 12 : 14, color: color)
          else
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  (compact
                          ? theme.textTheme.labelSmall
                          : theme.textTheme.labelMedium)
                      ?.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

enum WakeTone { info, success, warning, error, alarm }

/// Inline message block for errors, permission guidance and safety hints.
class WakeInfoBanner extends StatelessWidget {
  const WakeInfoBanner({
    super.key,
    required this.message,
    this.title,
    this.icon,
    this.tone = WakeTone.info,
    this.action,
    this.dense = false,
  });

  final String message;
  final String? title;
  final IconData? icon;
  final WakeTone tone;
  final Widget? action;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final wake = context.wakeColors;
    final (background, foreground) = switch (tone) {
      WakeTone.info => (scheme.secondaryContainer, scheme.onSecondaryContainer),
      WakeTone.success => (wake.successContainer, wake.onSuccessContainer),
      WakeTone.warning => (wake.warningContainer, wake.onWarningContainer),
      WakeTone.error => (scheme.errorContainer, scheme.onErrorContainer),
      WakeTone.alarm => (wake.alarmContainer, wake.onAlarmContainer),
    };
    final resolvedIcon =
        icon ??
        switch (tone) {
          WakeTone.info => Icons.info_outline_rounded,
          WakeTone.success => Icons.check_circle_outline_rounded,
          WakeTone.warning => Icons.warning_amber_rounded,
          WakeTone.error => Icons.error_outline_rounded,
          WakeTone.alarm => Icons.notifications_active_outlined,
        };

    return Container(
      padding: EdgeInsets.fromLTRB(
        dense ? AppSpace.sm : 14,
        dense ? 10 : 14,
        AppSpace.xs,
        dense ? 10 : 14,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.control,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(resolvedIcon, size: 19, color: foreground),
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: foreground),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: foreground, height: 1.45),
                ),
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: AppSpace.xs), action!],
        ],
      ),
    );
  }
}

/// Centered empty state with an optional action.
class WakeEmptyState extends StatelessWidget {
  const WakeEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpace.xl,
            vertical: compact ? AppSpace.lg : AppSpace.xxl,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: compact
                  ? 0
                  : (constraints.maxHeight - AppSpace.xxxl).clamp(
                      0,
                      double.infinity,
                    ),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Icon(
                      icon,
                      size: 30,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Text(
                      message,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ),
                  if (action != null) ...[
                    const SizedBox(height: AppSpace.lg),
                    action!,
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Rounded icon tile used as an avatar in lists and detail rows.
class WakeIconBadge extends StatelessWidget {
  const WakeIconBadge({
    super.key,
    required this.icon,
    this.color,
    this.background,
    this.size = 44,
    this.iconSize = 21,
  });

  final IconData icon;
  final Color? color;
  final Color? background;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? scheme.primaryContainer,
        borderRadius: BorderRadius.circular(size * .32),
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: color ?? scheme.onPrimaryContainer,
      ),
    );
  }
}

/// Small label used above values ("Arrival radius", "Transport").
class WakeFieldLabel extends StatelessWidget {
  const WakeFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text.toUpperCase(),
      style: theme.textTheme.labelSmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        letterSpacing: .9,
      ),
    );
  }
}

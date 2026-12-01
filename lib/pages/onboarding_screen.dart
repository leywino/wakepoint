import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/design/app_colors.dart';
import 'package:wakepoint/design/app_motion.dart';
import 'package:wakepoint/design/app_tokens.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _pageCount = 4;
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isApple =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  Future<void> _finish() async {
    await ref.read(settingsNotifierProvider.notifier).completeOnboarding();
  }

  void _next() {
    if (_page >= _pageCount - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: AppMotion.of(context, const Duration(milliseconds: 320)),
      curve: AppMotionTokens.emphasized,
    );
  }

  void _back() {
    _controller.previousPage(
      duration: AppMotion.of(context, const Duration(milliseconds: 320)),
      curve: AppMotionTokens.emphasized,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.xl,
                AppSpace.xs,
                AppSpace.xs,
                0,
              ),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                    ),
                    child: Icon(
                      Icons.navigation_rounded,
                      size: 17,
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSpace.xs),
                  Text(
                    appName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  TextButton(onPressed: _finish, child: const Text(labelSkip)),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (value) => setState(() => _page = value),
                children: [
                  _OnboardingPage(
                    step: 1,
                    icon: Icons.alarm_on_rounded,
                    title: 'Wake up at your stop',
                    body:
                        'WakePoint watches the area around your destination '
                        'and alerts you before you arrive — even when the app '
                        'is in the background.',
                  ),
                  _OnboardingPage(
                    step: 2,
                    icon: Icons.location_on_rounded,
                    title: 'Location, explained',
                    body: _isApple
                        ? 'WakePoint needs location access and "Always" '
                              'authorization so iOS can wake the app when you '
                              'reach your stop. iOS may ask for "While Using" '
                              'first; you can change it to Always in Settings. '
                              'Notifications deliver the alert.'
                        : 'WakePoint needs precise location and background '
                              'location access to detect your stop. It also '
                              'needs notifications. Full-screen alarm access '
                              'is optional but recommended so the alarm can '
                              'appear over the lock screen.',
                  ),
                  const _OnboardingPage(
                    step: 3,
                    icon: Icons.add_location_alt_rounded,
                    title: 'Add your first destination',
                    body:
                        'Search for a place, drop a pin on the map, choose how '
                        'you are travelling and set an arrival radius. You can '
                        'edit or delete destinations at any time.',
                  ),
                  const _OnboardingPage(
                    step: 4,
                    icon: Icons.route_rounded,
                    title: 'Start your trip',
                    body:
                        'Select a destination, then tap Start trip. You can '
                        'stop tracking from the app or from the trip '
                        'notification. Arrival alerts are best-effort: battery '
                        'savers and force-stopping the app can delay them.',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.xl,
                AppSpace.sm,
                AppSpace.xl,
                AppSpace.lg,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      for (var index = 0; index < _pageCount; index++)
                        AnimatedContainer(
                          duration: AppMotion.of(
                            context,
                            AppMotionTokens.normal,
                          ),
                          curve: AppMotionTokens.standard,
                          margin: const EdgeInsets.only(right: 6),
                          width: index == _page ? 24 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: index == _page
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outlineVariant,
                            borderRadius: AppRadius.pill,
                          ),
                        ),
                      const Spacer(),
                      Text(
                        '${_page + 1} / $_pageCount',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  AppSpace.hMd,
                  Row(
                    children: [
                      if (_page > 0) ...[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _back,
                            child: const Text(labelBack),
                          ),
                        ),
                        const SizedBox(width: AppSpace.sm),
                      ],
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: _next,
                          icon: Icon(
                            _page >= _pageCount - 1
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
                          ),
                          label: Text(
                            _page >= _pageCount - 1 ? 'Get started' : 'Next',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.step,
    required this.icon,
    required this.title,
    required this.body,
  });

  final int step;
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const padding = EdgeInsets.fromLTRB(
      AppSpace.xl,
      AppSpace.xxl,
      AppSpace.xl,
      AppSpace.xl,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - padding.vertical).clamp(
                0,
                double.infinity,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: SizedBox(
                    width: 190,
                    height: 190,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Transform.translate(
                          offset: const Offset(16, 12),
                          child: Container(
                            width: 142,
                            height: 142,
                            decoration: BoxDecoration(
                              color: context.wakeColors.surfaceSubtle,
                              borderRadius: BorderRadius.circular(44),
                              border: Border.all(
                                color: theme.colorScheme.outlineVariant,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(46),
                          ),
                          child: Icon(
                            icon,
                            size: 62,
                            color: theme.colorScheme.onPrimaryContainer,
                            semanticLabel: title,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                AppSpace.hXl,
                Text(
                  'STEP $step OF 4',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    letterSpacing: 1.2,
                  ),
                ),
                AppSpace.hXs,
                Text(
                  title,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: -.5,
                  ),
                ),
                AppSpace.hSm,
                Text(
                  body,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

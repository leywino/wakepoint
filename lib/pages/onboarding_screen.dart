import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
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
    if (_page >= 3) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: _finish, child: const Text('Skip')),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (value) => setState(() => _page = value),
                children: [
                  _OnboardingPage(
                    icon: Icons.alarm_on_rounded,
                    title: 'Wake up at your stop',
                    body:
                        'WakePoint monitors the area around your destination '
                        'and alerts you before you arrive — even when the app '
                        'is in the background.',
                  ),
                  _OnboardingPage(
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
                    icon: Icons.add_location_alt_rounded,
                    title: 'Add your first destination',
                    body:
                        'Search for a place, drop a pin on the map, choose how '
                        'you are travelling and set an arrival radius. You can '
                        'edit or delete destinations at any time.',
                  ),
                  const _OnboardingPage(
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
              padding: const EdgeInsets.all(s20),
              child: Row(
                children: [
                  Row(
                    children: List.generate(4, (index) {
                      final active = index == _page;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: s6),
                        width: active ? 22 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _next,
                    child: Text(_page >= 3 ? 'Get started' : 'Next'),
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
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(s32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: s48),
          Container(
            padding: const EdgeInsets.all(s24),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 64,
              color: theme.colorScheme.onPrimaryContainer,
              semanticLabel: title,
            ),
          ),
          const SizedBox(height: s32),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: s16),
          Text(
            body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}

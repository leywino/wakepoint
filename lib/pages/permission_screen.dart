import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/design/app_motion.dart';
import 'package:wakepoint/design/app_tokens.dart';
import 'package:wakepoint/design/widgets/wake_components.dart';
import 'package:wakepoint/pages/home_screen.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/providers/permissions/permission_notifier.dart';
import 'package:wakepoint/providers/permissions/permission_repository.dart';
import 'package:wakepoint/providers/permissions/permission_state.dart';

class PermissionScreen extends ConsumerStatefulWidget {
  const PermissionScreen({super.key});

  @override
  ConsumerState<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends ConsumerState<PermissionScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(permissionNotifierProvider.notifier).refresh();
    }
  }

  Future<void> _requestLocationPermission() async {
    final result = await ref
        .read(permissionNotifierProvider.notifier)
        .requestLocation();
    if (result == PermissionRequestResult.permanentlyDenied && mounted) {
      _openAppSettingsDialog(permLocation);
    }
  }

  Future<void> _requestNotificationPermission() async {
    final result = await ref
        .read(permissionNotifierProvider.notifier)
        .requestNotification();
    if (result == PermissionRequestResult.permanentlyDenied && mounted) {
      _openAppSettingsDialog(permNotification);
    }
  }

  Future<void> _requestBatteryPermission() async {
    final result = await ref
        .read(permissionNotifierProvider.notifier)
        .requestBatteryOptimization();
    if (result == PermissionRequestResult.permanentlyDenied && mounted) {
      _openAppSettingsDialog(permBattery);
    }
  }

  void _openAppSettingsDialog(String permissionName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.lock_outline_rounded),
        title: Text('$eyebrowStep1 $permissionName Required'),
        content: Text(msgPermissionExplanation(permissionName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(btnCancel),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await openAppSettings();
            },
            child: const Text(btnOpenSettings),
          ),
        ],
      ),
    );
  }

  bool get _isApple =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  Future<void> _completeSetup() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool('first_launch_completed', true);
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final permissions =
        ref.watch(permissionNotifierProvider).asData?.value ??
        const PermissionState();
    final isMandatoryGranted = permissions.isAuthorized;
    final grantedCount = [
      permissions.locationGranted,
      permissions.notificationGranted,
    ].where((granted) => granted).length;
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screen,
                  AppSpace.xl,
                  AppSpace.screen,
                  AppSpace.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 58,
                      height: 58,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Icon(
                          Icons.navigation_rounded,
                          size: 30,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    AppSpace.hLg,
                    Text(
                      titleWelcome,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.5,
                      ),
                    ),
                    AppSpace.hXs,
                    Text(
                      msgGrantPermissions,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    AppSpace.hLg,
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: AppRadius.pill,
                            child: LinearProgressIndicator(
                              value: grantedCount / 2,
                              minHeight: 6,
                              backgroundColor:
                                  theme.colorScheme.surfaceContainerHighest,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Text(
                          '$grantedCount of 2 granted',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    AppSpace.hXl,
                    WakeSectionHeader(
                      eyebrow: 'Step 1',
                      title: labelRequired,
                      subtitle: 'Needed for trip tracking and arrival alerts.',
                    ),
                    AppSpace.hSm,
                    WakeSurface(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.md,
                        vertical: AppSpace.xxs,
                      ),
                      child: Column(
                        children: [
                          _PermissionTile(
                            icon: Icons.location_on_outlined,
                            title: permLocation,
                            description: _isApple
                                ? msgLocationRequiredIos
                                : msgLocationRequired,
                            isGranted: permissions.locationGranted,
                            onPressed: _requestLocationPermission,
                          ),
                          const Divider(height: 1),
                          _PermissionTile(
                            icon: Icons.notifications_outlined,
                            title: permNotification,
                            description: msgNotificationRequired,
                            isGranted: permissions.notificationGranted,
                            onPressed: _requestNotificationPermission,
                          ),
                        ],
                      ),
                    ),
                    AppSpace.hLg,
                    if (_isApple)
                      _buildPlatformGuidance(context)
                    else ...[
                      WakeSectionHeader(
                        eyebrow: 'Recommended',
                        title: labelOptional,
                        subtitle: 'Improves reliability on aggressive battery savers.',
                      ),
                      AppSpace.hSm,
                      WakeSurface(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.md,
                          vertical: AppSpace.xxs,
                        ),
                        child: _PermissionTile(
                          icon: Icons.battery_saver_outlined,
                          title: permBattery,
                          description: msgBatteryRecommended,
                          isGranted: permissions.batteryOptimizationIgnored,
                          onPressed: _requestBatteryPermission,
                        ),
                      ),
                    ],
                    AppSpace.hMd,
                    Center(
                      child: Text(
                        'You can change these later in Settings.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                AppSpace.xs,
                AppSpace.screen,
                AppSpace.md,
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isMandatoryGranted ? _completeSetup : null,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                  ),
                  child: const Text(
                    btnGetStarted,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontFamily: kDefaultFont,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlatformGuidance(BuildContext context) {
    final theme = Theme.of(context);
    return WakeInfoBanner(
      tone: WakeTone.info,
      icon: Icons.phone_iphone_rounded,
      title: 'Background tips for iPhone',
      message:
          '• Set Location to Always and keep Precise Location on.\n'
          '• Keep WakePoint allowed in Background App Refresh.\n'
          '• Low Power Mode can delay background delivery.\n'
          '• If you force-quit WakePoint, iOS may not relaunch it for '
          'location events until you open it again.',
      action: TextButton(
        onPressed: openAppSettings,
        child: Text(
          btnOpenSettings,
          style: TextStyle(color: theme.colorScheme.onSecondaryContainer),
        ),
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.description,
    required this.isGranted,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool isGranted;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final grantedColor = theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isGranted
                  ? theme.colorScheme.primaryContainer
                  : theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(
              icon,
              size: 19,
              color: isGranted
                  ? theme.colorScheme.onPrimaryContainer
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.xs),
          AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotionTokens.fast),
            child: isGranted
                ? Padding(
                    key: const ValueKey('granted'),
                    padding: const EdgeInsets.only(top: 7, right: 6),
                    child: Icon(Icons.check, color: grantedColor, size: 22),
                  )
                : OutlinedButton(
                    key: const ValueKey('grant'),
                    onPressed: onPressed,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(72, 38),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.sm,
                      ),
                    ),
                    child: const Text(btnGrant),
                  ),
          ),
        ],
      ),
    );
  }
}

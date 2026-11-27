import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wakepoint/config/constants.dart';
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

  // Dialog for opening App Settings when permission is permanently denied
  void _openAppSettingsDialog(String permissionName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          '$permissionName Required',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        content: Text(
          msgPermissionExplanation(permissionName),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(btnCancel),
          ),
          TextButton(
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

  // Save first launch & navigate to home screen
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

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: s20,
                  vertical: s24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    verticalSpaceSmall,
                    _buildDescription(context),
                    const SizedBox(height: 24),
                    _buildPermissionSection(
                      context,
                      title: labelRequired,
                      permissions: [
                        _buildFlatPermissionTile(
                          permLocation,
                          _isApple
                              ? msgLocationRequiredIos
                              : msgLocationRequired,
                          permissions.locationGranted,
                          _requestLocationPermission,
                        ),
                        _buildFlatPermissionTile(
                          permNotification,
                          msgNotificationRequired,
                          permissions.notificationGranted,
                          _requestNotificationPermission,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_isApple)
                      _buildPlatformGuidance(context)
                    else
                      _buildPermissionSection(
                        context,
                        title: labelOptional,
                        permissions: [
                          _buildFlatPermissionTile(
                            permBattery,
                            msgBatteryRecommended,
                            permissions.batteryOptimizationIgnored,
                            _requestBatteryPermission,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: _buildGetStartedButton(isMandatoryGranted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFlatPermissionTile(
    String title,
    String description,
    bool isGranted,
    VoidCallback onPressed,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontFamily: kDefaultFont,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFamily: kDefaultFont,
                    color: Theme.of(context).textTheme.bodySmall?.color
                        ?.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: isGranted ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              shadowColor: Colors.transparent,
              minimumSize: const Size(s75, s40),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(s16),
                side: BorderSide(
                  color: Theme.of(context).colorScheme.primary
                      .withValues(alpha: 0.5),
                ),
              ),
            ),
            child: isGranted
                ? Icon(
                    Icons.check,
                    color: Theme.of(context).colorScheme.primary,
                  )
                : const Text(
                    btnGrant,
                    style: TextStyle(fontSize: s14, fontFamily: kDefaultFont),
                  ),
          ),
        ],
      ),
    );
  }

  // Helper to build the header with icon and title
  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.rocket_launch_rounded,
          size: s50,
          color: Theme.of(context).colorScheme.primary,
        ),
        verticalSpaceMedium,
        Text(
          titleWelcome,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold, fontFamily: kDefaultFont),
        ),
      ],
    );
  }

  // Helper to build the descriptive text
  Widget _buildDescription(BuildContext context) {
    return Text(
      msgGrantPermissions,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(fontFamily: kDefaultFont),
    );
  }

  Widget _buildPlatformGuidance(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Background tips for iPhone',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: s8),
            const Text(
              '• Set Location to Always and keep Precise Location on.\n'
              '• Keep WakePoint allowed in Background App Refresh.\n'
              '• Low Power Mode can delay background delivery.\n'
              '• If you force-quit WakePoint, iOS may not relaunch it for '
              'location events until you open it again.',
            ),
            const SizedBox(height: s8),
            TextButton(
              onPressed: openAppSettings,
              child: const Text(btnOpenSettings),
            ),
          ],
        ),
      ),
    );
  }

  // Helper to build a section of permissions (e.g., Required or Optional)
  Widget _buildPermissionSection(
    BuildContext context, {
    required String title,
    required List<Widget> permissions,
  }) {
    return Card(
      elevation: s2,
      clipBehavior: Clip.hardEdge,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: s10, vertical: s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontFamily: kDefaultFont),
            ),
            verticalSpaceSmall,
            ...permissions,
          ],
        ),
      ),
    );
  }

  // Helper to build the "Get Started" button
  Widget _buildGetStartedButton(bool isMandatoryGranted) {
    return ElevatedButton(
      onPressed: isMandatoryGranted ? _completeSetup : null,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: s10),
        minimumSize: const Size(double.infinity, s30),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s16)),
      ),
      child: const Text(
        btnGetStarted,
        style: TextStyle(
          fontSize: s16,
          fontWeight: FontWeight.bold,
          fontFamily: kDefaultFont,
        ),
      ),
    );
  }
}

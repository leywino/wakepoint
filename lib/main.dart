import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/design/app_theme.dart';
import 'package:wakepoint/design/app_tokens.dart';
import 'package:wakepoint/pages/home_screen.dart';
import 'package:wakepoint/pages/onboarding_screen.dart';
import 'package:wakepoint/pages/permission_screen.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/providers/permissions/permission_notifier.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/services/diagnostic_navigator_observer.dart';
import 'package:wakepoint/services/storage_schema.dart';
import 'package:wakepoint/utils/logger.dart';

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      tzdata.initializeTimeZones();
      try {
        await FlutterDisplayMode.setHighRefreshRate();
      } catch (_) {
        // Not supported on every platform (e.g. iOS). Safe to ignore.
      }

      final prefs = await SharedPreferences.getInstance();
      await initializeDiagnostics(prefs);
      // Never let a storage migration abort startup: the result is recorded
      // and the reading repositories tolerate legacy/corrupt values.
      final migration = await StorageMigrator(prefs).migrate();
      if (migration.changed) {
        log(
          'Storage migrated from v${migration.fromVersion} to '
          'v${migration.toVersion}.',
          tag: 'Startup',
        );
      }
      if (!migration.ok) {
        log(
          'Storage migration did not complete: ${migration.error}',
          tag: 'Startup',
        );
      }
      await flushDiagnostics();

      runApp(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MyApp(),
        ),
      );
    },
    (error, stackTrace) =>
        logError(error, stackTrace, context: 'Unhandled zone error'),
  );
}

/// Maps the stored preference to the Material theme mode.
ThemeMode themeModeFor(AppTheme theme) => switch (theme) {
  AppTheme.system => ThemeMode.system,
  AppTheme.light => ThemeMode.light,
  AppTheme.dark => ThemeMode.dark,
};

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsNotifierProvider);
    final permissions = ref.watch(permissionNotifierProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: appName,
      themeMode: themeModeFor(settings.theme),
      theme: WakeTheme.light(),
      darkTheme: WakeTheme.dark(),
      themeAnimationDuration: AppMotionTokens.normal,
      themeAnimationCurve: AppMotionTokens.standard,
      navigatorObservers: [DiagnosticNavigatorObserver()],
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: Theme.of(context).colorScheme.surface,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            systemNavigationBarDividerColor: Colors.transparent,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: !settings.onboardingCompleted
          ? const OnboardingScreen()
          : permissions.when(
              loading: () => const _SplashScreen(),
              error: (error, stackTrace) => const PermissionScreen(),
              data: (state) => state.isAuthorized
                  ? const HomeScreen()
                  : const PermissionScreen(),
            ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Icon(
                Icons.navigation_rounded,
                size: 36,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            Text(appName, style: theme.textTheme.headlineSmall),
            const SizedBox(height: AppSpace.xxl),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

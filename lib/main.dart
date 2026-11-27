import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/pages/home_screen.dart';
import 'package:wakepoint/pages/onboarding_screen.dart';
import 'package:wakepoint/pages/permission_screen.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/providers/permissions/permission_notifier.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  try {
    await FlutterDisplayMode.setHighRefreshRate();
  } catch (_) {
    // Not supported on every platform (e.g. iOS). Safe to ignore.
  }

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsNotifierProvider);
    final permissions = ref.watch(permissionNotifierProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.values[settings.theme.index],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF087E8B),
          brightness: Brightness.light,
        ),
        fontFamily: kDefaultFont,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        fontFamily: kDefaultFont,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF43C6B5),
          brightness: Brightness.dark,
        ),
      ),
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
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

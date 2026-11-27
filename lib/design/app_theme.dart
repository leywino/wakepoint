import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/design/app_colors.dart';
import 'package:wakepoint/design/app_motion.dart';
import 'package:wakepoint/design/app_tokens.dart';

/// The single source of truth for WakePoint's Material 3 themes.
abstract final class WakeTheme {
  static ThemeData light() => _build(
    brightness: Brightness.light,
    scheme: _lightScheme,
    wake: WakeColors.light,
  );

  static ThemeData dark() => _build(
    brightness: Brightness.dark,
    scheme: _darkScheme,
    wake: WakeColors.dark,
  );

  static const Color _seed = Color(0xFF0E7C7B);

  static final ColorScheme _lightScheme =
      ColorScheme.fromSeed(
        seedColor: _seed,
        brightness: Brightness.light,
      ).copyWith(
        primary: const Color(0xFF0B6B66),
        onPrimary: Colors.white,
        primaryContainer: const Color(0xFFD2F1EC),
        onPrimaryContainer: const Color(0xFF00201E),
        secondary: const Color(0xFF4B635F),
        onSecondary: Colors.white,
        secondaryContainer: const Color(0xFFD6E6E1),
        onSecondaryContainer: const Color(0xFF12201D),
        tertiary: const Color(0xFFA25C00),
        onTertiary: Colors.white,
        tertiaryContainer: const Color(0xFFFFE0B8),
        onTertiaryContainer: const Color(0xFF2E1A00),
        error: const Color(0xFFB3261E),
        onError: Colors.white,
        errorContainer: const Color(0xFFF9DEDC),
        onErrorContainer: const Color(0xFF410E0B),
        surface: const Color(0xFFF7FAF8),
        onSurface: const Color(0xFF161D1C),
        onSurfaceVariant: const Color(0xFF51625F),
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: const Color(0xFFF1F6F4),
        surfaceContainer: const Color(0xFFEAF1EF),
        surfaceContainerHigh: const Color(0xFFE3EBE8),
        surfaceContainerHighest: const Color(0xFFDCE5E2),
        outline: const Color(0xFF738481),
        outlineVariant: const Color(0xFFC6D3CF),
        inverseSurface: const Color(0xFF2A3331),
        onInverseSurface: const Color(0xFFEDF5F2),
        inversePrimary: const Color(0xFF6FD9D0),
        surfaceTint: Colors.transparent,
      );

  static final ColorScheme _darkScheme =
      ColorScheme.fromSeed(
        seedColor: _seed,
        brightness: Brightness.dark,
      ).copyWith(
        primary: const Color(0xFF62D9CF),
        onPrimary: const Color(0xFF003733),
        primaryContainer: const Color(0xFF00504B),
        onPrimaryContainer: const Color(0xFFC1F4EE),
        secondary: const Color(0xFFB2CCC6),
        onSecondary: const Color(0xFF1D3531),
        secondaryContainer: const Color(0xFF334B47),
        onSecondaryContainer: const Color(0xFFCEE9E3),
        tertiary: const Color(0xFFFFB95C),
        onTertiary: const Color(0xFF4A2800),
        tertiaryContainer: const Color(0xFF6A3C00),
        onTertiaryContainer: const Color(0xFFFFDCB0),
        error: const Color(0xFFFFB4AB),
        onError: const Color(0xFF690005),
        errorContainer: const Color(0xFF93000A),
        onErrorContainer: const Color(0xFFFFDAD6),
        surface: const Color(0xFF0B1211),
        onSurface: const Color(0xFFE2ECEA),
        onSurfaceVariant: const Color(0xFFA2B4B0),
        surfaceContainerLowest: const Color(0xFF060B0A),
        surfaceContainerLow: const Color(0xFF111A18),
        surfaceContainer: const Color(0xFF151F1D),
        surfaceContainerHigh: const Color(0xFF1B2725),
        surfaceContainerHighest: const Color(0xFF22302D),
        outline: const Color(0xFF6C7F7B),
        outlineVariant: const Color(0xFF2D3B38),
        inverseSurface: const Color(0xFFE2ECEA),
        onInverseSurface: const Color(0xFF26302E),
        inversePrimary: const Color(0xFF0B6B66),
        surfaceTint: Colors.transparent,
      );

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme scheme,
    required WakeColors wake,
  }) {
    final isDark = brightness == Brightness.dark;
    final textTheme = _textTheme(scheme);
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: kDefaultFont,
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      extensions: [wake],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: WakePageTransitionsBuilder(),
          TargetPlatform.iOS: WakePageTransitionsBuilder(),
          TargetPlatform.fuchsia: WakePageTransitionsBuilder(),
          TargetPlatform.linux: WakePageTransitionsBuilder(),
          TargetPlatform.macOS: WakePageTransitionsBuilder(),
          TargetPlatform.windows: WakePageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: scheme.onSurface, size: 22),
        actionsIconTheme: IconThemeData(color: scheme.onSurface, size: 22),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 22),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: .6,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.button),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
          side: BorderSide(color: scheme.outlineVariant),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.button),
          textStyle: textTheme.labelLarge,
          foregroundColor: scheme.onSurface,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 44),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.button),
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: scheme.onSurfaceVariant,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        floatingLabelStyle: textTheme.labelLarge?.copyWith(
          color: scheme.primary,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: 15,
        ),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.card,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primaryContainer,
        disabledColor: scheme.surfaceContainerHighest,
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        modalBackgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheet),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.control),
        insetPadding: const EdgeInsets.all(AppSpace.md),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        textColor: scheme.onSurface,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.control),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
        circularTrackColor: Colors.transparent,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primary.withValues(alpha: .22),
        selectionHandleColor: scheme.primary,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.surfaceContainerHighest,
        thumbColor: scheme.primary,
        overlayColor: scheme.primary.withValues(alpha: .12),
        trackHeight: 3,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: AppRadius.control,
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: scheme.onInverseSurface,
        ),
      ),
    );
  }

  static TextTheme _textTheme(ColorScheme scheme) {
    TextStyle style(
      double size,
      double height,
      FontWeight weight, {
      double spacing = 0,
    }) => TextStyle(
      fontFamily: kDefaultFont,
      fontSize: size,
      height: height,
      fontWeight: weight,
      letterSpacing: spacing,
      color: scheme.onSurface,
    );

    return TextTheme(
      displayLarge: style(44, 1.08, FontWeight.w700, spacing: -1),
      displayMedium: style(36, 1.12, FontWeight.w700, spacing: -.8),
      displaySmall: style(30, 1.16, FontWeight.w600, spacing: -.5),
      headlineLarge: style(28, 1.2, FontWeight.w700, spacing: -.4),
      headlineMedium: style(24, 1.25, FontWeight.w600, spacing: -.3),
      headlineSmall: style(21, 1.3, FontWeight.w600, spacing: -.2),
      titleLarge: style(19, 1.3, FontWeight.w600, spacing: -.1),
      titleMedium: style(16, 1.35, FontWeight.w600),
      titleSmall: style(14, 1.4, FontWeight.w600),
      bodyLarge: style(16, 1.5, FontWeight.w400),
      bodyMedium: style(14, 1.5, FontWeight.w400),
      bodySmall: style(12, 1.45, FontWeight.w400, spacing: .1),
      labelLarge: style(14, 1.2, FontWeight.w600, spacing: .1),
      labelMedium: style(12, 1.2, FontWeight.w600, spacing: .2),
      labelSmall: style(11, 1.2, FontWeight.w600, spacing: .3),
    );
  }
}

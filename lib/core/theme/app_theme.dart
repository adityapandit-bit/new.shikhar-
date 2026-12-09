import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'theme_controller.dart';

class AppColors {
  static const emerald = Color(0xFF087F5B);
  static const emeraldDark = Color(0xFF064E3B);
  static const mint = Color(0xFFDDF7EC);
  static const ink = Color(0xFF0D1B16);
  static const slate = Color(0xFF5D6B65);
  static const amber = Color(0xFFF4A62A);
  static const rose = Color(0xFFD6455D);
  static const blue = Color(0xFF2563EB);
  static const violet = Color(0xFF7C3AED);
  static const lime = Color(0xFFB7E36B);
}

class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 28.0;
}

class AppRadius {
  static const sm = 12.0;
  static const md = 18.0;
  static const lg = 24.0;
  static const xl = 30.0;
}

class AppTheme {
  static ThemeData light(ThemeController controller) => _build(Brightness.light, controller);

  static ThemeData dark(ThemeController controller) => _build(Brightness.dark, controller);

  static ThemeData _build(Brightness brightness, ThemeController controller) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.emerald,
      brightness: brightness,
      primary: dark ? const Color(0xFF63D8AE) : AppColors.emerald,
      secondary: dark ? const Color(0xFFA5D8C5) : const Color(0xFF295C4C),
      tertiary: dark ? const Color(0xFFF7C56B) : const Color(0xFF9A5B00),
      surface: dark ? const Color(0xFF0C1411) : const Color(0xFFF5F8F5),
    ).copyWith(
      surfaceContainerHighest: dark ? const Color(0xFF17231E) : const Color(0xFFEAF0EB),
      outlineVariant: dark ? const Color(0xFF26372F) : const Color(0xFFDCE5DE),
    );

    final baseText = Typography.material2021(platform: TargetPlatform.android).black;
    final textTheme = baseText.apply(
      fontFamily: 'Manrope',
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    ).copyWith(
      displayLarge: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900, letterSpacing: -1.8, height: 1.05),
      displayMedium: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: -1.4, height: 1.08),
      displaySmall: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: -1.2, height: 1.1),
      headlineLarge: const TextStyle(fontSize: 31, fontWeight: FontWeight.w900, letterSpacing: -1.0, height: 1.12),
      headlineMedium: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, letterSpacing: -0.8, height: 1.15),
      headlineSmall: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: -0.6, height: 1.18),
      titleLarge: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.35),
      titleMedium: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: -0.2),
      titleSmall: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      bodyLarge: const TextStyle(fontSize: 15, height: 1.55),
      bodyMedium: const TextStyle(fontSize: 13.5, height: 1.5),
      bodySmall: const TextStyle(fontSize: 12, height: 1.45),
      labelLarge: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 0.1),
      labelMedium: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
      labelSmall: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.4),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansDevanagari'],
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface.withValues(alpha: 0.92),
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.58),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 16),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          textStyle: textTheme.labelLarge,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          textStyle: textTheme.labelLarge,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(textStyle: textTheme.labelLarge),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface.withValues(alpha: 0.96),
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        labelTextStyle: WidgetStatePropertyAll(textTheme.labelMedium),
        height: 72,
        elevation: 0,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        selectedLabelTextStyle: textTheme.labelMedium,
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: 8,
        contentPadding: EdgeInsets.symmetric(horizontal: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        backgroundColor: scheme.surface,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: BorderSide(color: scheme.outlineVariant),
        labelStyle: textTheme.labelMedium,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant.withValues(alpha: 0.7), thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: scheme.onInverseSurface),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: scheme.inverseSurface, borderRadius: BorderRadius.circular(9)),
        textStyle: textTheme.labelSmall?.copyWith(color: scheme.onInverseSurface),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        borderRadius: BorderRadius.circular(999),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}

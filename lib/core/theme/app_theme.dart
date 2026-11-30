import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_sizes.dart';
import 'app_spacing.dart';

abstract final class AppTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.forest,
        primary: AppColors.forest,
        onPrimary: AppColors.white,
        primaryContainer: AppColors.card2,
        onPrimaryContainer: AppColors.forest,
        secondary: AppColors.ochreDeep,
        onSecondary: AppColors.white,
        tertiary: AppColors.ochreDeep,
        error: AppColors.brick,
        surface: AppColors.white,
        onSurface: AppColors.ink,
        onSurfaceVariant: AppColors.slate,
        surfaceContainerLowest: AppColors.white,
        surfaceContainerLow: AppColors.card,
        surfaceContainer: AppColors.card,
        surfaceContainerHigh: AppColors.card2,
        surfaceContainerHighest: AppColors.card2,
        outline: const Color(0xFF618070),
        outlineVariant: AppColors.line,
      ),
      scaffoldBackgroundColor: AppColors.paper,
    );

    return _common(base);
  }

  static ThemeData dark() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.forest2,
        brightness: Brightness.dark,
        primary: AppColors.ochre,
        onPrimary: AppColors.greenDeepest,
        primaryContainer: AppColors.darkSurface2,
        onPrimaryContainer: AppColors.ochre,
        secondary: AppColors.ochre,
        onSecondary: AppColors.greenDeepest,
        tertiary: AppColors.ochre,
        error: AppColors.darkError,
        surface: AppColors.darkBackground,
        onSurface: AppColors.darkText,
        onSurfaceVariant: const Color(0xFFD3DBD6),
        surfaceContainerLowest: AppColors.darkSurface,
        surfaceContainerLow: AppColors.darkBackground,
        surfaceContainer: AppColors.darkSurface2,
        surfaceContainerHigh: AppColors.darkSurface2,
        surfaceContainerHighest: AppColors.darkSurface2,
        outline: const Color(0xFF618070),
        outlineVariant: AppColors.forest2,
      ),
      scaffoldBackgroundColor: AppColors.darkBackground,
    );

    return _common(base);
  }

  /// Every text style gets the page text colour explicitly (a text style
  /// without a colour rendered white). Inside cards, CardScopeTheme and
  /// cardThemeOf() swap these colours for the card's own.
  static TextTheme _colorless(TextTheme t, Color onSurface) =>
      t.apply(bodyColor: onSurface, displayColor: onSurface);

  static ThemeData _common(ThemeData base) {
    final textTheme = _colorless(base.textTheme, base.colorScheme.onSurface);
    final dark = base.brightness == Brightness.dark;

    return base.copyWith(
      textTheme: textTheme.copyWith(
        headlineSmall: textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        titleLarge: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        titleMedium: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        titleSmall: textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        labelLarge: textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: base.scaffoldBackgroundColor,
        foregroundColor: base.colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: base.colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: dark ? AppColors.cream : AppColors.forest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? AppColors.darkSurface2 : AppColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: base.colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: base.colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(
            color: base.colorScheme.primary,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.ochre,
          foregroundColor: AppColors.greenDeepest,
          minimumSize: const Size.fromHeight(AppSizes.primaryButtonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSizes.primaryButtonHeight),
          side: BorderSide(color: base.colorScheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: AppSizes.navigationBarHeight,
        backgroundColor: dark ? AppColors.greenDeepest : AppColors.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: dark ? AppColors.forest : AppColors.line,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? (dark ? AppColors.ochre : AppColors.forest)
                : base.colorScheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: states.contains(WidgetState.selected)
                ? (dark ? AppColors.darkText : AppColors.forest)
                : base.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.forest
                : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.ochre
                : base.colorScheme.onSurface,
          ),
          side: WidgetStateProperty.all(
            BorderSide(color: base.colorScheme.outlineVariant),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: base.colorScheme.outlineVariant,
        space: AppSpacing.none,
      ),
    );
  }
}

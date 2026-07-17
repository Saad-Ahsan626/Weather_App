import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';

class AppTheme {
  // Inter is bundled locally (assets/fonts/Inter.ttf, a variable font whose
  // weight axis Flutter maps from TextStyle.fontWeight), so the app renders it
  // offline with no runtime network fetch.
  static const String _fontFamily = 'Inter';

  static ThemeData get darkTheme {
    // Base theme with Inter applied to every text slot.
    final ThemeData base = ThemeData(
      useMaterial3: true,
      fontFamily: _fontFamily,
      scaffoldBackgroundColor: AppColors.backgroundDark,
      primaryColor: AppColors.primaryPurple,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primaryPurple,
        secondary: AppColors.secondaryPurple,
        tertiary: AppColors.accentPurple,
        surface: AppColors.backgroundDark,
        onSurface: AppColors.textWhite,
      ),
    );

    // Overlay the app's typography scale on the semantic slots. The merged
    // styles carry no family of their own, so they inherit Inter from the base
    // text theme; bare `TextStyle`s in widgets still inherit Inter via
    // `bodyMedium`.
    final TextTheme textTheme = base.textTheme.merge(
      const TextTheme(
        titleLarge: AppTypography.titleLarge,
        titleMedium: AppTypography.titleMedium,
        titleSmall: AppTypography.titleSmall,
        headlineLarge: AppTypography.headlineLarge,
        bodyLarge: AppTypography.bodyLarge,
        bodyMedium: AppTypography.bodyMedium,
        bodySmall: AppTypography.bodySmall,
        labelSmall: AppTypography.labelSmall,
      ),
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.textWhite),
        titleTextStyle: textTheme.titleMedium,
      ),
    );
  }
}

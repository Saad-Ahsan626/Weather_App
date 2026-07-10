import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
import 'app_typography.dart';

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.backgroundDark,
      primaryColor: AppColors.primaryPurple,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primaryPurple,
        secondary: AppColors.secondaryPurple,
        tertiary: AppColors.accentPurple,
        surface: AppColors.backgroundDark,
        onSurface: AppColors.textWhite,
      ),
      textTheme: _textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.textWhite),
        titleTextStyle: _textTheme.titleMedium,
      ),
    );
  }

  // Single source of truth for text styling: the Figma font (Inter, BUG-001) is
  // applied to every slot, then the app's typography scale overrides the
  // semantic slots. Widgets that use bare `TextStyle`s still inherit Inter via
  // the default `bodyMedium`.
  static final TextTheme _textTheme = GoogleFonts.interTextTheme(
    ThemeData.dark().textTheme,
  ).merge(
    GoogleFonts.interTextTheme(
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
    ),
  );
}

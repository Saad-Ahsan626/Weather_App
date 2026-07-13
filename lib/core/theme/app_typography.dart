import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTypography {
  static const TextStyle titleLarge = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    color: AppColors.textWhite,
    letterSpacing: 0.4,
  );

  static const TextStyle titleMedium = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w600,
    color: AppColors.textWhite,
    letterSpacing: 0.36,
  );

  static const TextStyle titleSmall = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w500,
    color: AppColors.textWhite,
    letterSpacing: 0.35,
  );

  static const TextStyle headlineLarge = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.textWhite,
    letterSpacing: 0.38,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w400,
    color: AppColors.textWhite,
    letterSpacing: -0.41,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.textWhite,
    letterSpacing: -0.24,
  );

  // Secondary/tertiary text uses the light overlay greys (light ink) so it
  // stays legible on the dark background. The plain grey* tokens are dark ink
  // meant for a light theme and were nearly invisible here.
  static const TextStyle bodySmall = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.lightOverlaySecondary,
    letterSpacing: -0.08,
  );

  static const TextStyle labelSmall = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColors.lightOverlayTertiary,
    letterSpacing: 0.06,
  );
}

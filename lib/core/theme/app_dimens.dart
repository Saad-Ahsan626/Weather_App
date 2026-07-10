import 'package:flutter/animation.dart';

/// Centralized spacing scale (logical pixels). Using a fixed scale keeps
/// padding and gaps consistent across the app instead of scattering literals.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;
}

/// Corner radii used by cards, buttons, and sheets.
class AppRadii {
  AppRadii._();

  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double sheet = 30;
  static const double pill = 40;
}

/// Blur strengths for the app's glassmorphism (`BackdropFilter`) surfaces.
class AppBlur {
  AppBlur._();

  static const double soft = 10;
  static const double medium = 15;
  static const double strong = 20;
}

/// Opacity values for translucent overlays, borders, and de-emphasized text.
class AppOpacities {
  AppOpacities._();

  static const double glassFill = 0.1;
  static const double glassBorder = 0.2;
  static const double scrim = 0.25;
  static const double mutedText = 0.6;
  static const double subtleText = 0.7;
}

/// Standard animation durations.
class AppDurations {
  AppDurations._();

  static const Duration fast = Duration(milliseconds: 300);
  static const Duration medium = Duration(milliseconds: 500);
  static const Duration splash = Duration(milliseconds: 1500);
  static const Curve emphasizedIn = Curves.easeOutBack;
  static const Curve emphasizedOut = Curves.easeIn;
}

import 'package:flutter/material.dart';
import 'package:weather_app/core/utils/day_night.dart';
import 'package:weather_app/core/utils/weather_scene.dart';

/// Everything the home screen needs to dress itself for the current weather: the
/// full-scene background, the ink color that reads on that sky, and the accent
/// used to tint the forecast sheet + cards. Chosen from the weather condition
/// (and whether it is day at that location), so the home screen — for the user's
/// city *or* any saved city — reflects what the weather is actually doing.
class HomeScene {
  /// Full-scene background asset (house baked in).
  final String background;

  /// Primary header text/icon color that reads on this sky.
  final Color foreground;

  /// Secondary (de-emphasized) header color.
  final Color foregroundMuted;

  /// Translucent glass fill for the forecast sheet (alpha baked in).
  final Color sheetColor;

  /// Accent hue for the forecast + detail cards.
  final Color cardColor;

  const HomeScene({
    required this.background,
    required this.foreground,
    required this.foregroundMuted,
    required this.sheetColor,
    required this.cardColor,
  });
}

const String _dir = 'assets/home_screen';

// Deep navy for the light skies (sunny / foggy) where white text would wash out.
const Color _darkInk = Color(0xFF20224A);

// Per-weather accent hues — mid-dark, so white text on the sheet/cards stays
// legible while each condition gets its own vibe.
const Color _sunnyAccent = Color(0xFF6A54B8); // warm purple
const Color _rainAccent = Color(0xFF33496F); // storm blue
const Color _snowAccent = Color(0xFF3E5680); // cool steel blue
const Color _fogAccent = Color(0xFF474D63); // slate
const Color _nightAccent = Color(0xFF3E2E7E); // deep purple
const Color _cloudyDayAccent = Color(0xFF4F5B82); // overcast slate blue
const Color _cloudyNightAccent = Color(0xFF313A63); // deep overcast blue

HomeScene _scene(String file, Color ink, Color accent) => HomeScene(
  background: '$_dir/$file',
  foreground: ink,
  foregroundMuted: ink.withValues(alpha: 0.6),
  sheetColor: accent.withValues(alpha: 0.42),
  cardColor: accent,
);

/// Resolves the home scene for a WeatherAPI condition string and day/night flag.
///
/// Rain uses the rainy scene; cloud cover ("Partly cloudy", "Cloudy",
/// "Overcast") uses the cloudy scene with a day or night variant; fog/mist/haze
/// use the foggy scene; and clear/sunny skies use the bright day (or night)
/// scene. Matching is keyword-based so the many API variants ("Light rain
/// shower", "Patchy light drizzle", "Blowing snow", "Mist"…) all land right.
HomeScene homeSceneFor(String condition, bool isDay) {
  switch (weatherSceneKind(condition, isDay)) {
    case WeatherSceneKind.snow:
      return _scene('snow.jpeg', Colors.white, _snowAccent);
    case WeatherSceneKind.rain:
      return _scene('rainy.jpeg', Colors.white, _rainAccent);
    case WeatherSceneKind.fog:
      return _scene('foggy.jpeg', _darkInk, _fogAccent);
    case WeatherSceneKind.cloudy:
      // Bright overcast sky by day (dark ink), dark cloudy night (white ink).
      return isDay
          ? _scene('cloudy_day.jpeg', _darkInk, _cloudyDayAccent)
          : _scene('cloudy_night.jpeg', Colors.white, _cloudyNightAccent);
    case WeatherSceneKind.night:
      return _scene('night.jpeg', Colors.white, _nightAccent);
    case WeatherSceneKind.clearDay:
      return _scene('sunny.jpeg', _darkInk, _sunnyAccent);
  }
}

/// Neutral scene for when there is no weather yet (loading / error), picked from
/// the device clock so the screen isn't jarringly wrong before data arrives.
HomeScene fallbackHomeScene() {
  return isDaytime()
      ? _scene('sunny.jpeg', _darkInk, _sunnyAccent)
      : _scene('night.jpeg', Colors.white, _nightAccent);
}

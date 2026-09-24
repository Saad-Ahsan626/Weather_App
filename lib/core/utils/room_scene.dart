import 'package:flutter/material.dart';
import 'package:weather_app/core/utils/day_night.dart';
import 'package:weather_app/core/utils/weather_scene.dart';

/// Everything the room-temperature screen needs to dress itself for the current
/// weather: the full-scene background plus the ink and card-glass colors that
/// stay legible on it. Chosen from the weather condition (and whether it is day
/// at that location), so the screen reflects what the weather is actually doing.
class RoomScene {
  /// Full-scene background asset.
  final String background;

  /// Whether the sky is bright (sunny/foggy) — those want dark ink; dark scenes
  /// (rain/snow/night) want white ink.
  final bool isLight;

  /// Primary text/icon color for content that sits on the scene.
  final Color ink;

  /// Secondary (de-emphasized) ink.
  final Color inkMuted;

  /// Glass fill for the choice cards (light frosted by day, dark by night).
  final Color cardColor;

  const RoomScene({
    required this.background,
    required this.isLight,
    required this.ink,
    required this.inkMuted,
    required this.cardColor,
  });
}

const String _dir = 'assets/room_temperature';
const Color _darkInk = Color(0xFF20224A);

RoomScene _light(String file) => RoomScene(
  background: '$_dir/$file',
  isLight: true,
  ink: _darkInk,
  // See home_scene.dart: dark ink needs the extra opacity on bright art.
  inkMuted: _darkInk.withValues(alpha: 0.85),
  cardColor: Colors.white.withValues(alpha: 0.32),
);

RoomScene _dark(String file) => RoomScene(
  background: '$_dir/$file',
  isLight: false,
  ink: Colors.white,
  inkMuted: Colors.white.withValues(alpha: 0.7),
  cardColor: const Color(0xFF1F1D47).withValues(alpha: 0.28),
);

/// Resolves the room scene for a WeatherAPI condition string and day/night flag.
RoomScene roomSceneFor(String condition, bool isDay) {
  switch (weatherSceneKind(condition, isDay)) {
    case WeatherSceneKind.snow:
      return _dark('snow.jpeg');
    case WeatherSceneKind.rain:
      return _dark('rainy.jpeg');
    case WeatherSceneKind.cloudy:
      // No dedicated cloudy asset in assets/room_temperature yet, so cloudy
      // reuses the rainy (overcast, dark) scene. Add cloudy_day/cloudy_night
      // here once those assets exist.
      return _dark('rainy.jpeg');
    case WeatherSceneKind.fog:
      return _light('foggy.jpeg');
    case WeatherSceneKind.smoke:
      // No dedicated smoky asset in assets/room_temperature, so smoke/haze
      // reuses the light foggy scene here (the home screen has its own smoky.jpg).
      return _light('foggy.jpeg');
    case WeatherSceneKind.night:
      return _dark('night.jpeg');
    case WeatherSceneKind.clearDay:
      return _light('day.jpeg');
  }
}

/// Neutral scene for when there is no weather yet (loading / error), from the
/// device clock so the screen isn't jarringly wrong before data arrives.
RoomScene fallbackRoomScene() {
  return isDaytime() ? _light('day.jpeg') : _dark('night.jpeg');
}

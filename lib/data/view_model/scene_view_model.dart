import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/utils/home_scene.dart';
import 'package:weather_app/core/utils/room_scene.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';

/// The home scene resolved from the current weather (or a device-clock fallback
/// while loading/error).
///
/// Derived so the scene — and the handful of `Color.withValues` allocations it
/// builds — is computed **once per weather change** and shared by every widget
/// that reads it, instead of being recomputed inside each `Consumer` and on
/// every drag frame of the forecast sheet. The `select` means this only
/// recomputes when the underlying `WeatherModel` actually changes, not on every
/// unrelated rebuild of the weather provider.
final homeSceneProvider = Provider<HomeScene>((ref) {
  final data = ref.watch(
    weatherViewModelProvider.select((s) => s.asData?.value),
  );
  return data != null
      ? homeSceneFor(data.weatherCondition, data.isDay)
      : fallbackHomeScene();
});

/// The room-temperature scene resolved from the current weather (or a
/// device-clock fallback while loading/error). See [homeSceneProvider] for why
/// this is memoized in a provider rather than computed in the widget.
final roomSceneProvider = Provider<RoomScene>((ref) {
  final data = ref.watch(
    weatherViewModelProvider.select((s) => s.asData?.value),
  );
  return data != null
      ? roomSceneFor(data.weatherCondition, data.isDay)
      : fallbackRoomScene();
});

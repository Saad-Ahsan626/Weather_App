import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/error/app_exception.dart';
import 'package:weather_app/core/utils/location_service.dart';
import 'package:weather_app/data/models/weather_model.dart';
import 'package:weather_app/data/repository/weather_repository.dart';

final weatherRepositoryProvider = Provider<WeatherRepository>((ref) {
  return WeatherRepository();
});

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

class WeatherViewModel extends AsyncNotifier<WeatherModel> {
  String? homeCity;
  @override
  Future<WeatherModel> build() async {
    return _fetchInitialWeather();
  }

  Future<WeatherModel> _fetchInitialWeather() async {
    // Location and network errors propagate as typed AppExceptions so the UI can
    // show a specific, actionable state (e.g. enable location) instead of
    // silently falling back to a hard-coded city.
    final locationService = ref.read(locationServiceProvider);
    final position = await locationService.getCurrentPosition();
    final data = await _fetchWeather(
      '${position.latitude},${position.longitude}',
    );
    homeCity = data.cityName;
    return data;
  }

  Future<WeatherModel> _fetchWeather(String query) async {
    final repository = ref.read(weatherRepositoryProvider);
    return await repository.getWeatherForCity(query);
  }

  /// Loads weather for a searched city. On success the state updates to the new
  /// city and this returns `null`; on failure it returns the typed error
  /// **without** discarding the currently displayed weather (so a bad search
  /// doesn't blank out the home screen). The caller decides how to surface it.
  Future<AppException?> fetchWeatherForCity(String query) async {
    try {
      final data = await _fetchWeather(query);
      state = AsyncValue.data(data);
      return null;
    } catch (e) {
      return asAppException(e);
    }
  }

  /// Returns to the user's original location. The home city is resolved once at
  /// startup (via GPS) and cached in [homeCity], so this just re-fetches that
  /// city by name — no flaky GPS re-query needed. Only when the home city was
  /// never resolved (initial load failed) does it fall back to a GPS lookup.
  ///
  /// On failure it preserves the weather already on screen (so tapping Home
  /// while viewing a saved city doesn't blank the UI) and returns the typed
  /// error for the caller to surface; only an initial load with nothing to show
  /// falls through to the full error state.
  Future<AppException?> fetchWeatherForCurrentLocation() async {
    final previous = state;
    state = const AsyncValue.loading();
    try {
      final data = homeCity != null
          ? await _fetchWeather(homeCity!)
          : await _fetchInitialWeather();
      state = AsyncValue.data(data);
      return null;
    } catch (e) {
      final failure = asAppException(e);
      if (previous is AsyncData<WeatherModel>) {
        state = previous; // keep the weather that was already displayed
      } else {
        state = AsyncValue.error(failure, StackTrace.current);
      }
      return failure;
    }
  }
}

final weatherViewModelProvider =
    AsyncNotifierProvider<WeatherViewModel, WeatherModel>(() {
      return WeatherViewModel();
    });

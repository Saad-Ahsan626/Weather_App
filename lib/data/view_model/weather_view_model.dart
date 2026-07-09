import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    try {
      final locationService = ref.read(locationServiceProvider);
      final position = await locationService.getCurrentPosition();
      final data = await _fetchWeather('${position.latitude},${position.longitude}');
      homeCity = data.cityName;
      return data;
    } catch (e) {
      final data = await _fetchWeather('Lahore');
      homeCity = data.cityName;
      return data;
    }
  }

  Future<WeatherModel> _fetchWeather(String query) async {
    final repository = ref.read(weatherRepositoryProvider);
    return await repository.getWeatherForCity(query);
  }

  Future<bool> fetchWeatherForCity(String query) async {
    state = const AsyncValue.loading();
    try {
      final data = await _fetchWeather(query);
      state = AsyncValue.data(data);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<void> fetchWeatherForCurrentLocation() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetchInitialWeather());
  }
}

final weatherViewModelProvider =
    AsyncNotifierProvider<WeatherViewModel, WeatherModel>(() {
      return WeatherViewModel();
    });

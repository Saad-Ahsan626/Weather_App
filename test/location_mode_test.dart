// A user who declines location must never be dragged back into a GPS lookup,
// and the city they pick by hand must survive. Both were real defects: reading
// the weather provider used to start a location request, and a background
// lookup then overwrote the chosen city seconds later.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/core/error/app_exception.dart';
import 'package:weather_app/core/utils/location_service.dart';
import 'package:weather_app/data/models/city_suggestion.dart';
import 'package:weather_app/data/models/weather_model.dart';
import 'package:weather_app/data/repository/weather_repository.dart';
import 'package:weather_app/data/view_model/location_mode_view_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:weather_app/main.dart' show noProviderRetry;

WeatherModel _city(String name) => WeatherModel(
  cityName: name,
  temperature: 20,
  weatherCondition: 'Clear',
  highTemp: 22,
  lowTemp: 14,
  iconPath: '',
  airQuality: '1-Low',
  uvIndex: 1,
  sunrise: '',
  windSpeed: 1,
  windDirection: 'N',
  rainFall: 0,
  feelsLike: 20,
  humidity: 50,
  visibility: 10,
  pressure: 1000,
  hourlyForecast: const [],
  weeklyForecast: const [],
);

/// Fails loudly if anything asks for the device's location.
class _NoLocationService extends LocationService {
  int calls = 0;

  @override
  Future<String> resolveHomeQuery() async {
    calls++;
    throw StateError('location must not be requested in manual mode');
  }
}

class _FakeRepository implements WeatherRepository {
  final List<String> queries = [];
  final bool fail;

  _FakeRepository({this.fail = false});

  @override
  Future<WeatherModel> getWeatherForCity(String city) async {
    queries.add(city);
    if (fail) throw const CityNotFoundException();
    return _city(city);
  }

  @override
  Future<List<CitySuggestion>> searchCities(String query) async => const [];
}

ProviderContainer _container({
  required LocationMode mode,
  required _NoLocationService location,
  required _FakeRepository repository,
}) {
  final container = ProviderContainer(
    retry: noProviderRetry,
    overrides: [
      initialLocationModeProvider.overrideWithValue(mode),
      locationServiceProvider.overrideWithValue(location),
      weatherRepositoryProvider.overrideWithValue(repository),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('while a city is being chosen, nothing asks for location', () async {
    final location = _NoLocationService();
    final repository = _FakeRepository();
    final container = _container(
      mode: const ManualPending(),
      location: location,
      repository: repository,
    );

    container.read(weatherViewModelProvider.notifier); // triggers build()
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(location.calls, 0, reason: 'no GPS lookup may start');
    expect(repository.queries, isEmpty);
    expect(container.read(weatherViewModelProvider).isLoading, isTrue);
  });

  test('a hand-picked city loads instead of the device location', () async {
    final location = _NoLocationService();
    final repository = _FakeRepository();
    final container = _container(
      mode: const ManualPending(),
      location: location,
      repository: repository,
    );
    container.read(weatherViewModelProvider.notifier);

    container.read(locationModeProvider.notifier).useCity('London');
    final weather = await container.read(weatherViewModelProvider.future);

    expect(weather.cityName, 'London');
    expect(location.calls, 0);
    expect(repository.queries, ['London']);

    // And it stays put — no abandoned lookup arrives later to replace it.
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(
      container.read(weatherViewModelProvider).asData?.value.cityName,
      'London',
    );
  });

  test('the chosen city is remembered for the next launch', () async {
    final container = _container(
      mode: const ManualPending(),
      location: _NoLocationService(),
      repository: _FakeRepository(),
    );
    container.read(locationModeProvider.notifier).useCity('Paris');
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(manualCityPrefsKey), 'Paris');

    // Granting location later clears it.
    container.read(locationModeProvider.notifier).useDeviceLocation();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(prefs.getString(manualCityPrefsKey), isNull);
  });

  test('a failure is reported at once, not hidden behind a spinner', () async {
    final container = _container(
      mode: const ManualCity('Nowhere'),
      location: _NoLocationService(),
      repository: _FakeRepository(fail: true),
    );

    await expectLater(
      container.read(weatherViewModelProvider.future),
      throwsA(isA<CityNotFoundException>()),
    );
    expect(
      container.read(weatherViewModelProvider).hasError,
      isTrue,
      reason: 'the UI must be able to show the error immediately',
    );
  });
}

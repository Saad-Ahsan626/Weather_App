import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/core/utils/weather_cache_store.dart';
import 'package:weather_app/data/models/weather_model.dart';

WeatherModel _sample() => WeatherModel(
  cityName: 'San Cristóbal de las Casas',
  country: 'Mexico',
  temperature: 21.5,
  weatherCondition: 'Patchy light drizzle',
  highTemp: 24,
  lowTemp: 15,
  iconPath: 'assets/icons/big_icons/Sun cloud angled rain.png',
  isDay: true,
  airQuality: '2-Low Health Risk',
  uvIndex: 4,
  sunrise: '06:12 AM',
  sunset: '07:45 PM',
  windSpeed: 12,
  windDirection: 'NW',
  windDegree: 320,
  rainFall: 0.3,
  feelsLike: 20,
  humidity: 65,
  visibility: 10,
  pressure: 1012,
  hourlyForecast: [
    HourlyForecastModel(
      hour: 9,
      amPm: 'AM',
      temperature: 21,
      iconPath: '',
      chanceOfRain: 40,
      isActive: true,
    ),
  ],
  weeklyForecast: [
    WeeklyForecastModel(day: 'Mon', temperature: 22, iconPath: '', isActive: true),
  ],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('read returns null when nothing is cached', () async {
    expect(await WeatherCacheStore.read('19.44,-99.13'), isNull);
  });

  test('round-trips a snapshot for the same query', () async {
    const query = '16.74,-92.64';
    await WeatherCacheStore.save(query, _sample());

    final restored = await WeatherCacheStore.read(query);
    expect(restored, isNotNull);
    expect(restored!.cityName, 'San Cristóbal de las Casas');
    expect(restored.country, 'Mexico');
    expect(restored.temperature, 21.5);
    expect(restored.humidity, 65);
    expect(restored.hourlyForecast.single.chanceOfRain, 40);
    expect(restored.weeklyForecast.single.day, 'Mon');
  });

  test('a restored snapshot is marked as cached with its save time', () async {
    const query = '16.74,-92.64';
    final before = DateTime.now();
    await WeatherCacheStore.save(query, _sample());

    expect(_sample().cachedAt, isNull); // live data carries no cache time
    final cachedAt = (await WeatherCacheStore.read(query))!.cachedAt;
    expect(cachedAt, isNotNull);
    expect(
      cachedAt!.isBefore(before.subtract(const Duration(seconds: 1))),
      isFalse,
    );
  });

  test('read returns null for a different location (avoids wrong-city data)', () async {
    await WeatherCacheStore.save('16.74,-92.64', _sample());
    expect(await WeatherCacheStore.read('51.50,-0.12'), isNull);
  });

  test('a newer save overwrites the previous snapshot', () async {
    const query = '16.74,-92.64';
    await WeatherCacheStore.save(query, _sample());

    final updated = WeatherModel(
      cityName: 'Somewhere Else',
      temperature: 5,
      weatherCondition: 'Snow',
      highTemp: 6,
      lowTemp: 1,
      iconPath: '',
      airQuality: '',
      uvIndex: 0,
      sunrise: '',
      windSpeed: 3,
      windDirection: 'N',
      rainFall: 0,
      feelsLike: 3,
      humidity: 80,
      visibility: 8,
      pressure: 1000,
      hourlyForecast: const [],
      weeklyForecast: const [],
    );
    await WeatherCacheStore.save(query, updated);

    final restored = await WeatherCacheStore.read(query);
    expect(restored!.cityName, 'Somewhere Else');
    expect(restored.temperature, 5);
  });
}

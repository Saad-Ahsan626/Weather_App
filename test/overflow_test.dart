// App-wide overflow guard: every screen must lay out without a RenderFlex
// overflow across a matrix of real (and sub-real) phone sizes and accessibility
// text scales. Onboarding has its own dedicated matrix in
// onboarding_layout_test.dart; this covers the data-dense screens (which are the
// real overflow surface) in their data, loading, and error states.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/core/error/app_exception.dart';
import 'package:weather_app/core/utils/room_thermal_model.dart';
import 'package:weather_app/data/models/weather_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:weather_app/presentation/screens/city_search_screen.dart';
import 'package:weather_app/presentation/screens/home_screen.dart';
import 'package:weather_app/presentation/screens/room_temp_screen.dart';

// Deliberately long strings stress the horizontal layout.
WeatherModel _fakeWeather() => WeatherModel(
  cityName: 'San Cristóbal de las Casas',
  temperature: 21,
  weatherCondition: 'Patchy light drizzle possible',
  highTemp: 24,
  lowTemp: 15,
  iconPath: '',
  isDay: true,
  airQuality: 'Moderate',
  uvIndex: 11,
  sunrise: '06:12 AM',
  sunset: '07:45 PM',
  windSpeed: 12,
  windDirection: 'NW',
  windDegree: 320,
  rainFall: 0,
  feelsLike: 20,
  humidity: 65,
  visibility: 10,
  pressure: 1012,
  hourlyForecast: [
    HourlyForecastModel(hour: 9, amPm: 'AM', temperature: 21, iconPath: ''),
    HourlyForecastModel(hour: 12, amPm: 'PM', temperature: 24, iconPath: ''),
  ],
  weeklyForecast: [
    WeeklyForecastModel(day: 'Mon', temperature: 22, iconPath: ''),
    WeeklyForecastModel(day: 'Tue', temperature: 23, iconPath: ''),
  ],
);

class _DataVM extends WeatherViewModel {
  @override
  Future<WeatherModel> build() async {
    homeCity = 'San Cristóbal de las Casas';
    return _fakeWeather();
  }
}

class _LoadingVM extends WeatherViewModel {
  @override
  Future<WeatherModel> build() => Completer<WeatherModel>().future; // never done
}

class _ErrorVM extends WeatherViewModel {
  @override
  Future<WeatherModel> build() async => throw const NetworkException();
}

// width x height in logical px. 300x480 is below any real device (extra
// margin). The last four are tablets/foldables, portrait and landscape: from
// Android 16 those ignore the app's portrait preference, so they have to lay
// out too.
const List<Size> sizes = [
  Size(300, 480),
  Size(320, 480),
  Size(320, 568),
  Size(360, 640),
  Size(360, 720),
  Size(375, 667),
  Size(411, 731),
  Size(430, 932),
  Size(600, 960),
  Size(800, 1280),
  Size(960, 600),
  Size(1280, 800),
];
const List<double> scales = [1.0, 1.3, 1.5];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'saved_cities': [
        'London',
        'San Cristóbal de las Casas',
        'Llanfairpwllgwyngyllgogerychwyrndrobwllllantysiliogogogoch',
      ],
      'temp_unit': 'celsius',
      'onboarding_seen': true,
    });
  });

  Widget host(Widget child, WeatherViewModel Function() vm) => ProviderScope(
    overrides: [weatherViewModelProvider.overrideWith(vm)],
    child: MaterialApp(home: child),
  );

  Future<void> assertNoOverflow(
    WidgetTester tester,
    String name,
    Widget Function() build,
    WeatherViewModel Function() vm,
  ) async {
    final failures = <String>[];
    for (final size in sizes) {
      for (final scale in scales) {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = scale;

        await tester.pumpWidget(host(build(), vm));
        await tester.pump(const Duration(milliseconds: 350));

        Object? ex;
        while ((ex = tester.takeException()) != null) {
          failures.add('$name size=$size scale=$scale :: $ex');
        }
      }
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    expect(failures, isEmpty, reason: failures.join('\n'));
  }

  testWidgets('RoomTemp lays out with no overflow', (tester) async {
    await assertNoOverflow(
      tester,
      'RoomTemp',
      () => const RoomTempScreen(outdoor: OutdoorConditions(currentTemp: 21)),
      _DataVM.new,
    );
  });

  testWidgets('Home (data) lays out with no overflow', (tester) async {
    await assertNoOverflow(tester, 'Home/data', HomeScreen.new, _DataVM.new);
  });

  testWidgets('Home (loading) lays out with no overflow', (tester) async {
    await assertNoOverflow(
      tester,
      'Home/loading',
      HomeScreen.new,
      _LoadingVM.new,
    );
  });

  testWidgets('Home (error) lays out with no overflow', (tester) async {
    await assertNoOverflow(tester, 'Home/error', HomeScreen.new, _ErrorVM.new);
  });

  testWidgets('CitySearch lays out with no overflow', (tester) async {
    await assertNoOverflow(
      tester,
      'CitySearch',
      CitySearchScreen.new,
      _DataVM.new,
    );
  });
}

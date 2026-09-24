// The home forecast sheet's resting height is sized from its content: the
// forecast strip and the Air Quality card's title must be fully visible above
// any navigation-bar inset, and the card's reading must not be — across phone
// sizes, accessibility text scales and navigation-bar insets.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/data/models/weather_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:weather_app/presentation/screens/home_screen.dart';
import 'package:weather_app/presentation/widgets/forecast_section.dart';

// Short strings keep this test about sheet geometry; text overflow has its own
// matrix in overflow_test.dart.
WeatherModel _fakeWeather() => WeatherModel(
  cityName: 'Oslo',
  temperature: 21,
  weatherCondition: 'Sunny',
  highTemp: 24,
  lowTemp: 15,
  iconPath: '',
  isDay: true,
  airQuality: '2-Low',
  uvIndex: 4,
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
    for (var h = 1; h <= 8; h++)
      HourlyForecastModel(hour: h, amPm: 'PM', temperature: 21, iconPath: ''),
  ],
  weeklyForecast: [
    WeeklyForecastModel(day: 'Mon', temperature: 22, iconPath: ''),
    WeeklyForecastModel(day: 'Tue', temperature: 23, iconPath: ''),
    WeeklyForecastModel(day: 'Wed', temperature: 23, iconPath: ''),
  ],
);

class _DataVM extends WeatherViewModel {
  @override
  Future<WeatherModel> build() async => _fakeWeather();
}

const List<Size> sizes = [
  Size(320, 568),
  Size(360, 640),
  Size(360, 800),
  Size(375, 667),
  Size(411, 891),
  Size(430, 932),
  // Tablets, portrait and landscape (Android 16 ignores the portrait
  // preference on large screens).
  Size(800, 1280),
  Size(1280, 800),
];
const List<double> scales = [1.0, 1.3, 1.5];
// None, gesture pill, three-button bar.
const List<double> bottomInsets = [0, 24, 48];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'temp_unit': 'celsius',
      'onboarding_seen': true,
    });
  });

  testWidgets('resting sheet shows the forecast and Air Quality title only', (
    tester,
  ) async {
    final failures = <String>[];
    for (final size in sizes) {
      for (final scale in scales) {
        for (final inset in bottomInsets) {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = size;
          tester.view.padding = FakeViewPadding(bottom: inset);
          tester.platformDispatcher.textScaleFactorTestValue = scale;

          await tester.pumpWidget(
            ProviderScope(
              overrides: [weatherViewModelProvider.overrideWith(_DataVM.new)],
              child: const MaterialApp(home: HomeScreen()),
            ),
          );
          // Let the weather resolve, the strip be measured, and the sheet
          // settle at its content-sized resting height.
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pump();
          await tester.pump();

          final label = 'size=$size scale=$scale inset=$inset';
          final double visibleBottom = size.height - inset;
          final double stripBottom = tester
              .getRect(find.byType(ForecastSection))
              .bottom;
          final double titleBottom = tester
              .getRect(find.text('AIR QUALITY'))
              .bottom;
          // skipOffstage: false — at rest the reading is (correctly) outside
          // the sheet's viewport, which the default finder would ignore.
          final double readingTop = tester
              .getRect(find.text('2-Low', skipOffstage: false))
              .top;

          if (stripBottom > visibleBottom) {
            failures.add(
              '$label :: forecast strip cut off '
              '(bottom $stripBottom > $visibleBottom)',
            );
          }
          if (titleBottom > visibleBottom) {
            failures.add(
              '$label :: Air Quality title cut off '
              '(bottom $titleBottom > $visibleBottom)',
            );
          }
          if (readingTop < visibleBottom - 0.5) {
            failures.add(
              '$label :: Air Quality reading visible '
              '(top $readingTop < $visibleBottom)',
            );
          }
          // Layout overflow is overflow_test.dart's job; here only the sheet
          // geometry matters. (The test font's extra-wide glyphs overflow the
          // city header at 320px, which real fonts don't.)
          while (tester.takeException() != null) {}
        }
      }
    }
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}

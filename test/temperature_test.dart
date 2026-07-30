import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/core/utils/temperature.dart';

void main() {
  group('temperature conversion', () {
    test('celsiusToFahrenheit at known points', () {
      expect(celsiusToFahrenheit(0), 32);
      expect(celsiusToFahrenheit(100), 212);
      expect(celsiusToFahrenheit(-40), -40); // the crossover point
      expect(celsiusToFahrenheit(37), closeTo(98.6, 1e-9));
    });

    test('convertFromCelsius only converts for Fahrenheit', () {
      expect(convertFromCelsius(20, TempUnit.celsius), 20);
      expect(convertFromCelsius(0, TempUnit.fahrenheit), 32);
      expect(convertFromCelsius(100, TempUnit.fahrenheit), 212);
    });

    test('formatTemp rounds and toggles the degree symbol', () {
      expect(formatTemp(23.4, TempUnit.celsius), '23°');
      expect(formatTemp(23.6, TempUnit.celsius), '24°');
      expect(formatTemp(0, TempUnit.fahrenheit), '32°');
      expect(formatTemp(20, TempUnit.celsius, degreeSymbol: false), '20');
    });
  });
}
